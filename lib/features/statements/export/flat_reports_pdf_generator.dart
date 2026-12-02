import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../bills/domain/bill_instance_models.dart';
import '../../expenses/domain/expense_draft_models.dart';
import '../../expenses/domain/expense_models.dart';
import '../../members/domain/membership_models.dart';
import '../../personal_ledger/domain/personal_balance.dart';
import '../../personal_ledger/domain/personal_repayment.dart';
import '../../personal_ledger/domain/personal_transaction.dart';
import '../../settlements/domain/member_outstanding_balance_models.dart';
import '../../settlements/domain/settlement_models.dart';

/// Deterministic multi-page A4 PDF generator for Shared Statements,
/// Personal Statements, and Analytics Reports.
///
/// Uses `Rs. ` ASCII-safe currency formatting so built-in PDF fonts never
/// drop Unicode rupee glyphs, and uses `pw.MultiPage` + `pw.TableHelper`
/// so arbitrary transaction counts paginate cleanly without clipping.
class FlatReportsPdfGenerator {
  const FlatReportsPdfGenerator();

  static String formatRsPaise(int paise, {bool showPlus = false}) {
    final prefix = paise < 0 ? '-Rs. ' : (showPlus && paise > 0 ? '+Rs. ' : 'Rs. ');
    final abs = paise.abs();
    final rupees = abs ~/ 100;
    final rem = (abs % 100).toString().padLeft(2, '0');
    return '$prefix$rupees.$rem';
  }

  static String formatDate(DateTime dt) {
    final l = dt.toLocal();
    return '${l.year}-${l.month.toString().padLeft(2, '0')}-${l.day.toString().padLeft(2, '0')}';
  }

  static String _memberName(String? id, List<FlatMember> members) {
    if (id == null) return 'Flatmate';
    for (final m in members) {
      if (m.id == id || m.userId == id) return m.fullName;
    }
    return 'Flatmate';
  }

  static String _categoryLabel(ExpenseCategory c) => switch (c) {
        ExpenseCategory.rent => 'Rent',
        ExpenseCategory.electricity => 'Electricity',
        ExpenseCategory.wifi => 'Wi-Fi',
        ExpenseCategory.groceries => 'Groceries',
        ExpenseCategory.food => 'Food',
        ExpenseCategory.transport => 'Transport',
        ExpenseCategory.household => 'Household',
        ExpenseCategory.water => 'Water',
        ExpenseCategory.gas => 'Gas',
        ExpenseCategory.other => 'Other',
      };

  Future<Uint8List> generateSharedStatementPdf({
    required String flatName,
    required String periodLabel,
    required List<Expense> expenses,
    required List<FlatMember> members,
    required List<MemberOutstandingBalance> balances,
    required List<Settlement> settlements,
    required List<BillInstance> bills,
    DateTime? generatedAt,
  }) async {
    final now = (generatedAt ?? DateTime.now()).toLocal();
    final activeExpenses = expenses.where((e) => e.status.isActive).toList();
    final totalActivePaise =
        activeExpenses.fold<int>(0, (s, e) => s + e.amount.paise);
    final totalSettledPaise = settlements
        .where((s) => s.status == SettlementStatus.completed)
        .fold<int>(0, (s, e) => s + e.amount.paise);
    final totalOwedPaise = balances
        .where((b) => b.outstandingBalancePaise < 0)
        .fold<int>(0, (s, b) => s + b.outstandingBalancePaise.abs());

    final doc = pw.Document(
      title: 'FlatMaates Shared Statement - $flatName',
      author: 'FlatMaates',
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (ctx) => _footer(ctx, now, 'Shared Financial Statement'),
        build: (ctx) => [
          _headerBanner(
            title: 'Shared Financial Statement',
            subtitle: '$flatName · $periodLabel',
            generatedAt: now,
          ),
          pw.SizedBox(height: 14),
          _summaryBox([
            ('Total Shared Expenses (Active)', formatRsPaise(totalActivePaise)),
            ('Total Settled (Completed)', formatRsPaise(totalSettledPaise)),
            ('Total Outstanding Owed', formatRsPaise(totalOwedPaise)),
            ('Total Expenses Count', '${expenses.length} (${activeExpenses.length} active)'),
          ]),
          pw.SizedBox(height: 16),
          _sectionTitle('Shared Expenses'),
          if (expenses.isEmpty)
            _emptyNote('No shared expenses recorded for this period.')
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              headers: const ['Date', 'Description', 'Category', 'Paid By', 'Amount', 'Status'],
              data: expenses.map((e) {
                return [
                  formatDate(e.occurredAt),
                  e.description,
                  _categoryLabel(e.category),
                  _memberName(e.payerMemberId ?? e.createdBy, members),
                  formatRsPaise(e.amount.paise),
                  e.status.dbValue,
                ];
              }).toList(),
            ),
          pw.SizedBox(height: 16),
          _sectionTitle('Member Balances'),
          if (balances.isEmpty)
            _emptyNote('No member balance records.')
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              headers: const ['Member', 'Paid (Credit)', 'Share (Debit)', 'Net Balance'],
              data: balances.map((b) {
                return [
                  _memberName(b.memberId, members),
                  formatRsPaise(b.ledgerCreditPaise),
                  formatRsPaise(b.ledgerDebitPaise),
                  formatRsPaise(b.outstandingBalancePaise, showPlus: true),
                ];
              }).toList(),
            ),
          pw.SizedBox(height: 16),
          _sectionTitle('Settlements'),
          if (settlements.isEmpty)
            _emptyNote('No settlements recorded for this period.')
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              headers: const ['Date', 'From', 'To', 'Amount', 'Status'],
              data: settlements.map((s) {
                return [
                  formatDate(s.confirmedAt ?? s.initiatedAt),
                  _memberName(s.fromMemberId, members),
                  _memberName(s.toMemberId, members),
                  formatRsPaise(s.amount.paise),
                  s.status.dbValue,
                ];
              }).toList(),
            ),
          pw.SizedBox(height: 16),
          _sectionTitle('Utility & Recurring Bills'),
          if (bills.isEmpty)
            _emptyNote('No utility bills recorded for this period.')
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              headers: const ['Due Date', 'Month', 'Expected', 'Actual', 'Status'],
              data: bills.map((b) {
                return [
                  formatDate(b.dueDate),
                  formatDate(b.billingMonth),
                  formatRsPaise(b.expectedAmount.paise),
                  b.actualAmount == null ? '-' : formatRsPaise(b.actualAmount!.paise),
                  b.status.dbValue,
                ];
              }).toList(),
            ),
        ],
      ),
    );

    return doc.save();
  }

  Future<Uint8List> generatePersonalStatementPdf({
    required String flatName,
    required String memberName,
    required String currentMemberId,
    required String periodLabel,
    required List<PersonalTransaction> transactions,
    required List<PersonalRepayment> repayments,
    required List<PersonalBalance> personalBalances,
    required List<FlatMember> members,
    DateTime? generatedAt,
  }) async {
    final now = (generatedAt ?? DateTime.now()).toLocal();
    final activeTx = transactions
        .where((t) => t.status == PersonalTransactionStatus.recorded)
        .toList();
    final givenPaise = activeTx
        .where((t) => t.fromMemberId == currentMemberId)
        .fold<int>(0, (s, t) => s + t.amountPaise);
    final receivedPaise = activeTx
        .where((t) => t.toMemberId == currentMemberId)
        .fold<int>(0, (s, t) => s + t.amountPaise);
    final netPositionPaise =
        personalBalances.fold<int>(0, (s, b) => s + b.balancePaise);

    final doc = pw.Document(
      title: 'FlatMaates Personal Statement - $memberName',
      author: 'FlatMaates',
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (ctx) => _footer(ctx, now, 'Personal Statement (Isolated)'),
        build: (ctx) => [
          _headerBanner(
            title: 'Personal Statement',
            subtitle: 'Flat: $flatName · Member: $memberName · $periodLabel',
            generatedAt: now,
          ),
          pw.SizedBox(height: 14),
          _summaryBox([
            ('Money Given', formatRsPaise(givenPaise)),
            ('Money Received', formatRsPaise(receivedPaise)),
            ('Net Personal Position', formatRsPaise(netPositionPaise, showPlus: true)),
            ('Personal Transactions', '${transactions.length}'),
          ]),
          pw.SizedBox(height: 16),
          _sectionTitle('Outstanding Personal Obligations'),
          if (personalBalances.isEmpty)
            _emptyNote('No outstanding personal balances.')
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              headers: const ['Flatmate', 'Net Balance'],
              data: personalBalances.map((b) {
                return [
                  _memberName(b.memberId, members),
                  formatRsPaise(b.balancePaise, showPlus: true),
                ];
              }).toList(),
            ),
          pw.SizedBox(height: 16),
          _sectionTitle('Personal Transactions'),
          if (transactions.isEmpty)
            _emptyNote('No personal transactions recorded for this period.')
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              headers: const ['Date', 'Direction', 'Person', 'Description', 'Amount', 'Status'],
              data: transactions.map((t) {
                final isOutgoing = t.fromMemberId == currentMemberId;
                final otherId = isOutgoing ? t.toMemberId : t.fromMemberId;
                final person = _memberName(otherId, members);
                final direction = isOutgoing ? 'You -> $person' : '$person -> You';
                return [
                  formatDate(t.occurredAt),
                  direction,
                  person,
                  t.description ?? '-',
                  formatRsPaise(t.amountPaise),
                  t.status.dbValue,
                ];
              }).toList(),
            ),
          pw.SizedBox(height: 16),
          _sectionTitle('Personal Repayments'),
          if (repayments.isEmpty)
            _emptyNote('No personal repayments recorded for this period.')
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              headers: const ['Date', 'From', 'To', 'Amount', 'Status'],
              data: repayments.map((r) {
                return [
                  formatDate(r.occurredAt),
                  _memberName(r.fromMemberId, members),
                  _memberName(r.toMemberId, members),
                  formatRsPaise(r.amountPaise),
                  r.status.dbValue,
                ];
              }).toList(),
            ),
        ],
      ),
    );

    return doc.save();
  }

  Future<Uint8List> generateAnalyticsReportPdf({
    required String flatName,
    required String periodLabel,
    required List<Expense> expenses,
    required List<FlatMember> members,
    required List<MemberOutstandingBalance> balances,
    required List<Settlement> settlements,
    required List<PersonalTransaction> personalTransactions,
    required List<PersonalRepayment> personalRepayments,
    required List<BillInstance> bills,
    required String currentMemberId,
    DateTime? generatedAt,
  }) async {
    final now = (generatedAt ?? DateTime.now()).toLocal();
    final activeExpenses = expenses.where((e) => e.status.isActive).toList();
    final totalPaise =
        activeExpenses.fold<int>(0, (s, e) => s + e.amount.paise);
    final highestPaise = activeExpenses.isEmpty
        ? 0
        : activeExpenses.map((e) => e.amount.paise).reduce((a, b) => a > b ? a : b);
    final lowestPaise = activeExpenses.isEmpty
        ? 0
        : activeExpenses.map((e) => e.amount.paise).reduce((a, b) => a < b ? a : b);

    final distinctMonths = activeExpenses
        .map((e) => '${e.occurredAt.year}-${e.occurredAt.month}')
        .toSet()
        .length;
    final avgMonthlyPaise =
        distinctMonths == 0 ? 0 : totalPaise ~/ distinctMonths;

    final catMap = <String, int>{};
    for (final e in activeExpenses) {
      final label = _categoryLabel(e.category);
      catMap[label] = (catMap[label] ?? 0) + e.amount.paise;
    }
    final sortedCats = catMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    final settledPaise = settlements
        .where((s) => s.status == SettlementStatus.completed)
        .fold<int>(0, (s, e) => s + e.amount.paise);
    final pendingSettlementPaise = settlements
        .where((s) => s.status == SettlementStatus.pending)
        .fold<int>(0, (s, e) => s + e.amount.paise);

    final activePersonal = personalTransactions
        .where((t) => t.status == PersonalTransactionStatus.recorded)
        .toList();
    final personalGivenPaise = activePersonal
        .where((t) => t.fromMemberId == currentMemberId)
        .fold<int>(0, (s, t) => s + t.amountPaise);
    final personalReceivedPaise = activePersonal
        .where((t) => t.toMemberId == currentMemberId)
        .fold<int>(0, (s, t) => s + t.amountPaise);
    final confirmedRepayPaise = personalRepayments
        .where((r) => r.status.isRecorded)
        .fold<int>(0, (s, r) => s + r.amountPaise);

    final doc = pw.Document(
      title: 'FlatMaates Analytics Report - $flatName',
      author: 'FlatMaates',
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        footer: (ctx) => _footer(ctx, now, 'Analytics Report'),
        build: (ctx) => [
          _headerBanner(
            title: 'Analytics Report',
            subtitle: '$flatName · $periodLabel',
            generatedAt: now,
          ),
          pw.SizedBox(height: 14),
          _sectionTitle('Expense Overview'),
          _summaryBox([
            ('Total Shared Expense', formatRsPaise(totalPaise)),
            ('Average Monthly Expense', formatRsPaise(avgMonthlyPaise)),
            ('Highest Expense', formatRsPaise(highestPaise)),
            ('Lowest Expense', formatRsPaise(lowestPaise)),
            ('Active Expenses Count', '${activeExpenses.length}'),
          ]),
          pw.SizedBox(height: 14),
          _sectionTitle('Category Analytics'),
          if (sortedCats.isEmpty)
            _emptyNote('No active expenses in selected period.')
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              headers: const ['Category', 'Total Spend', 'Share %'],
              data: sortedCats.map((entry) {
                final pct = totalPaise == 0
                    ? '0%'
                    : '${((entry.value * 100) / totalPaise).toStringAsFixed(1)}%';
                return [entry.key, formatRsPaise(entry.value), pct];
              }).toList(),
            ),
          pw.SizedBox(height: 14),
          _sectionTitle('Member Analytics'),
          if (balances.isEmpty)
            _emptyNote('No member analytics available.')
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              headers: const ['Member', 'Amount Paid', 'Consumed Share', 'Net Balance'],
              data: balances.map((b) {
                return [
                  _memberName(b.memberId, members),
                  formatRsPaise(b.ledgerCreditPaise),
                  formatRsPaise(b.ledgerDebitPaise),
                  formatRsPaise(b.outstandingBalancePaise, showPlus: true),
                ];
              }).toList(),
            ),
          pw.SizedBox(height: 14),
          _sectionTitle('Settlement Analytics'),
          _summaryBox([
            ('Total Settled', formatRsPaise(settledPaise)),
            ('Pending Settlements', formatRsPaise(pendingSettlementPaise)),
            ('Total Settlement Count', '${settlements.length}'),
          ]),
          pw.SizedBox(height: 14),
          _sectionTitle('Personal Analytics (Isolated)'),
          _summaryBox([
            ('Total Personal Received', formatRsPaise(personalReceivedPaise)),
            ('Total Personal Given', formatRsPaise(personalGivenPaise)),
            ('Confirmed Repayments', formatRsPaise(confirmedRepayPaise)),
          ]),
          pw.SizedBox(height: 14),
          _sectionTitle('Utility & Recurring Bills'),
          if (bills.isEmpty)
            _emptyNote('No utility bills in selected period.')
          else
            pw.TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
              cellStyle: const pw.TextStyle(fontSize: 8.5),
              headers: const ['Due Date', 'Month', 'Expected', 'Actual', 'Status'],
              data: bills.map((b) {
                return [
                  formatDate(b.dueDate),
                  formatDate(b.billingMonth),
                  formatRsPaise(b.expectedAmount.paise),
                  b.actualAmount == null ? '-' : formatRsPaise(b.actualAmount!.paise),
                  b.status.dbValue,
                ];
              }).toList(),
            ),
        ],
      ),
    );

    return doc.save();
  }

  pw.Widget _headerBanner({
    required String title,
    required String subtitle,
    required DateTime generatedAt,
  }) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColors.indigo50,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: PdfColors.indigo200, width: 0.7),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'FlatMaates',
            style: pw.TextStyle(
              fontSize: 11,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.indigo900,
            ),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            title,
            style: pw.TextStyle(fontSize: 17, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 3),
          pw.Text(subtitle, style: const pw.TextStyle(fontSize: 10)),
          pw.SizedBox(height: 2),
          pw.Text(
            'Generated: ${formatDate(generatedAt)}',
            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
          ),
        ],
      ),
    );
  }

  pw.Widget _sectionTitle(String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 6),
      child: pw.Text(
        title,
        style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold),
      ),
    );
  }

  pw.Widget _emptyNote(String msg) {
    return pw.Text(
      msg,
      style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey700),
    );
  }

  pw.Widget _summaryBox(List<(String, String)> rows) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300, width: 0.6),
        borderRadius: pw.BorderRadius.circular(4),
      ),
      child: pw.Column(
        children: rows
            .map(
              (r) => pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 2),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(r.$1, style: const pw.TextStyle(fontSize: 9.5)),
                    pw.Text(
                      r.$2,
                      style: pw.TextStyle(
                        fontSize: 9.5,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            )
            .toList(),
      ),
    );
  }

  pw.Widget _footer(pw.Context ctx, DateTime now, String docType) {
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 8),
      decoration: const pw.BoxDecoration(
        border: pw.Border(
          top: pw.BorderSide(color: PdfColors.grey400, width: 0.5),
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'FlatMaates · $docType · ${formatDate(now)}',
            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
          ),
          pw.Text(
            'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
            style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
          ),
        ],
      ),
    );
  }
}

import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../domain/canonical_statement_dto.dart';

/// Deterministic A4 PDF generator for a finalized [CanonicalStatementDto].
///
/// Consumes ONLY the finalized statement snapshot DTO — never queries
/// Supabase/Drift, never embeds credentials/tokens, and never recalculates
/// operational financial records.
class MonthlyStatementPdfGenerator {
  const MonthlyStatementPdfGenerator();

  Future<Uint8List> generate(CanonicalStatementDto dto) async {
    final doc = pw.Document(
      title: 'FlatMaates Monthly Statement ${dto.billingMonth.value}',
      author: 'FlatMaates',
      creator: 'FlatMaates',
    );

    final periodLabel = StatementFormatters.formatPeriodRange(
      dto.periodStartAt,
      dto.periodEndAt,
    );
    final finalizedLabel = StatementFormatters.formatTimestampUtc(
      dto.finalizedAt,
    );

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        footer: (context) => pw.Container(
          padding: const pw.EdgeInsets.only(top: 12),
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              top: pw.BorderSide(color: PdfColors.grey400, width: 0.5),
            ),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Generated from FlatMaates',
                    style: const pw.TextStyle(
                      fontSize: 9,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    'Statement ID: ${dto.statementId}',
                    style: const pw.TextStyle(
                      fontSize: 8,
                      color: PdfColors.grey700,
                    ),
                  ),
                  pw.Text(
                    'Finalized: $finalizedLabel',
                    style: const pw.TextStyle(
                      fontSize: 8,
                      color: PdfColors.grey700,
                    ),
                  ),
                ],
              ),
              pw.Text(
                'Page ${context.pageNumber} of ${context.pagesCount}',
                style: const pw.TextStyle(
                  fontSize: 9,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          ),
        ),
        build: (context) => [
          _buildHeader(dto, periodLabel),
          pw.SizedBox(height: 18),
          _buildFinancialSummary(dto),
          pw.SizedBox(height: 18),
          _buildCategoryBreakdown(dto),
          pw.SizedBox(height: 18),
          _buildMemberSummary(dto),
          pw.SizedBox(height: 18),
          _buildSettlementSummary(dto),
        ],
      ),
    );

    return doc.save();
  }

  pw.Widget _buildHeader(CanonicalStatementDto dto, String periodLabel) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(14),
      decoration: pw.BoxDecoration(
        color: PdfColors.grey100,
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: PdfColors.grey300),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                'FlatMaates',
                style: const pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Text(
                'Monthly Financial Statement',
                style: const pw.TextStyle(fontSize: 13),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                'Flat: ${dto.flatName}',
                style: const pw.TextStyle(
                  fontSize: 11,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Text(
                'Period: $periodLabel (${dto.billingMonth.value})',
                style: const pw.TextStyle(fontSize: 10),
              ),
            ],
          ),
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: pw.BoxDecoration(
              color: PdfColors.green100,
              borderRadius: pw.BorderRadius.circular(4),
              border: pw.Border.all(color: PdfColors.green700),
            ),
            child: pw.Text(
              dto.status.dbValue,
              style: const pw.TextStyle(
                fontSize: 10,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.green900,
              ),
            ),
          ),
        ],
      ),
    );
  }

  pw.Widget _buildFinancialSummary(CanonicalStatementDto dto) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionTitle('Financial Summary'),
        pw.SizedBox(height: 6),
        _keyValueTable([
          ('Total Expenses', _money(dto.totalExpensePaise)),
          ('Completed Settlements', _money(dto.totalCompletedSettlementPaise)),
          ('Pending Settlements', _money(dto.totalPendingSettlementPaise)),
          ('Closing Outstanding', _money(dto.closingNetBalancePaise)),
        ]),
      ],
    );
  }

  pw.Widget _buildCategoryBreakdown(CanonicalStatementDto dto) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionTitle('Category Breakdown'),
        pw.SizedBox(height: 6),
        if (dto.categories.isEmpty)
          pw.Text(
            'No expenses recorded for this period.',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
          )
        else
          pw.TableHelper.fromTextArray(
            headerStyle: const pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
            ),
            cellStyle: const pw.TextStyle(fontSize: 10),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerRight,
              2: pw.Alignment.centerRight,
            },
            headers: const ['Category', 'Count', 'Amount'],
            data: dto.categories
                .map(
                  (c) => [
                    c.category.dbValue,
                    '${c.expenseCount}',
                    _money(c.amountPaise),
                  ],
                )
                .toList(growable: false),
          ),
      ],
    );
  }

  pw.Widget _buildMemberSummary(CanonicalStatementDto dto) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionTitle('Member Summary'),
        pw.SizedBox(height: 6),
        if (dto.members.isEmpty)
          pw.Text(
            'No active member records in this statement.',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
          )
        else
          pw.TableHelper.fromTextArray(
            headerStyle: const pw.TextStyle(
              fontSize: 9,
              fontWeight: pw.FontWeight.bold,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
            cellAlignments: {
              0: pw.Alignment.centerLeft,
              1: pw.Alignment.centerRight,
              2: pw.Alignment.centerRight,
              3: pw.Alignment.centerRight,
            },
            headers: const ['Member', 'Paid', 'Share', 'Outstanding'],
            data: dto.members
                .map(
                  (m) => [
                    m.displayName,
                    _money(m.totalPaidPaise),
                    _money(m.totalSharePaise),
                    _money(m.closingOutstandingPaise),
                  ],
                )
                .toList(growable: false),
          ),
      ],
    );
  }

  pw.Widget _buildSettlementSummary(CanonicalStatementDto dto) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _sectionTitle('Settlement Summary'),
        pw.SizedBox(height: 6),
        _keyValueTable([
          ('Completed', _money(dto.totalCompletedSettlementPaise)),
          ('Pending (excluded from closing)', _money(dto.totalPendingSettlementPaise)),
          ('Cancelled (excluded from closing)', _money(dto.totalCancelledSettlementPaise)),
        ]),
      ],
    );
  }

  pw.Widget _sectionTitle(String title) {
    return pw.Text(
      title,
      style: const pw.TextStyle(
        fontSize: 12,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.blueGrey900,
      ),
    );
  }

  pw.Widget _keyValueTable(List<(String, String)> rows) {
    return pw.Table(
      border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
      columnWidths: {
        0: const pw.FlexColumnWidth(2),
        1: const pw.FlexColumnWidth(1),
      },
      children: rows
          .map(
            (r) => pw.TableRow(
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Text(r.$1, style: const pw.TextStyle(fontSize: 10)),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Align(
                    alignment: pw.Alignment.centerRight,
                    child: pw.Text(
                      r.$2,
                      style: const pw.TextStyle(
                        fontSize: 10,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          )
          .toList(growable: false),
    );
  }

  /// Uses ASCII `Rs.` in built-in Type1 Helvetica so glyphs always render cleanly
  /// without requiring bundled font assets, while preserving exact grouped
  /// integer-paise formatting (`StatementFormatters.formatInr`).
  String _money(int paise) =>
      StatementFormatters.formatInr(paise).replaceFirst('₹', 'Rs. ');
}

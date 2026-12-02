import 'dart:io';
import 'dart:typed_data';

import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/core/utils/money.dart';
import 'package:flatmaates/features/auth/domain/auth_user.dart';
import 'package:flatmaates/features/auth/presentation/auth_providers.dart';
import 'package:flatmaates/features/bills/domain/bill_instance_models.dart';
import 'package:flatmaates/features/expenses/domain/expense_draft_models.dart';
import 'package:flatmaates/features/expenses/domain/expense_models.dart';
import 'package:flatmaates/features/expenses/domain/expenses_repository.dart';
import 'package:flatmaates/features/expenses/presentation/expenses_providers.dart';
import 'package:flatmaates/features/expenses/presentation/shared_ledger_screen.dart';
import 'package:flatmaates/features/flat/domain/flat_models.dart';
import 'package:flatmaates/features/flat/presentation/flat_providers.dart';
import 'package:flatmaates/features/flat/presentation/flat_settings_screen.dart';
import 'package:flatmaates/features/members/domain/membership_models.dart';
import 'package:flatmaates/features/members/domain/members_repository.dart';
import 'package:flatmaates/features/members/presentation/members_providers.dart';
import 'package:flatmaates/features/payments/domain/payment_event_models.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_balance.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_repayment.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_transaction.dart';
import 'package:flatmaates/features/settlements/domain/member_outstanding_balance_models.dart';
import 'package:flatmaates/features/settlements/domain/settlement_models.dart';
import 'package:flatmaates/features/statements/export/flat_reports_pdf_generator.dart';
import 'package:flatmaates/features/statements/export/statement_share_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';

class _FakeMembersRepository implements MembersRepository {
  _FakeMembersRepository(this.members);

  final List<FlatMember> members;
  String? removedMemberId;
  String? removedReason;
  bool leftFlatCalled = false;

  @override
  Future<Result<FlatMember>> changeMemberRole({
    required String memberId,
    required FlatRole newRole,
  }) async {
    return Success(members.first);
  }

  @override
  Future<Result<List<FlatMember>>> getFlatMembers(String flatId) async =>
      Success(members);

  @override
  Future<Result<void>> leaveFlat(String flatId) async {
    leftFlatCalled = true;
    return const Success<void>(null);
  }

  @override
  Future<Result<void>> removeMember(String memberId, {String? reason}) async {
    removedMemberId = memberId;
    removedReason = reason;
    return const Success<void>(null);
  }

  @override
  Future<Result<void>> transferOwnership({
    required String flatId,
    required String targetMemberId,
  }) async {
    return const Success<void>(null);
  }
}

class _FakeShareAdapter implements PdfShareAdapter {
  String? lastSharedPath;
  bool fileExistedAtShareTime = false;

  @override
  Future<ShareResultStatus> shareFile({
    required String filePath,
    required String fileName,
    required String subject,
    required String text,
  }) async {
    lastSharedPath = filePath;
    fileExistedAtShareTime = await File(filePath).exists();
    return ShareResultStatus.success;
  }
}

void main() {
  group('FlatReportsPdfGenerator', () {
    const gen = FlatReportsPdfGenerator();
    final now = DateTime.utc(2026, 12, 1);

    final members = [
      FlatMember(
        id: 'm1',
        flatId: 'f1',
        userId: 'u1',
        role: FlatRole.owner,
        status: MembershipStatus.active,
        joinedAt: now,
        fullName: 'Devant Pal',
      ),
      FlatMember(
        id: 'm2',
        flatId: 'f1',
        userId: 'u2',
        role: FlatRole.member,
        status: MembershipStatus.active,
        joinedAt: now,
        fullName: 'Rahul Sharma',
      ),
    ];

    test('generates valid Shared, Personal, and Analytics PDFs with 0 items', () async {
      final sharedBytes = await gen.generateSharedStatementPdf(
        flatName: 'Test Flat',
        periodLabel: 'Dec 2026',
        expenses: const [],
        members: members,
        balances: const [],
        settlements: const [],
        bills: const [],
      );
      expect(String.fromCharCodes(sharedBytes.take(5)), '%PDF-');

      final personalBytes = await gen.generatePersonalStatementPdf(
        flatName: 'Test Flat',
        memberName: 'Devant Pal',
        currentMemberId: 'm1',
        periodLabel: 'Dec 2026',
        transactions: const [],
        repayments: const [],
        personalBalances: const [],
        members: members,
      );
      expect(String.fromCharCodes(personalBytes.take(5)), '%PDF-');

      final analyticsBytes = await gen.generateAnalyticsReportPdf(
        flatName: 'Test Flat',
        periodLabel: 'This Year',
        expenses: const [],
        members: members,
        balances: const [],
        settlements: const [],
        personalTransactions: const [],
        personalRepayments: const [],
        bills: const [],
        currentMemberId: 'm1',
      );
      expect(String.fromCharCodes(analyticsBytes.take(5)), '%PDF-');
    });

    test('generates multi-page Shared PDF with 110 expenses including CANCELLED', () async {
      final expenses = List.generate(110, (i) {
        return Expense(
          id: 'e-$i',
          flatId: 'f1',
          createdBy: 'u1',
          payerMemberId: i.isEven ? 'm1' : 'm2',
          amount: Money.fromPaise(15000 + i * 100),
          description: 'Shared Expense Item #$i with long description text',
          category: ExpenseCategory.groceries,
          occurredAt: now.subtract(Duration(days: i % 25)),
          createdAt: now,
          updatedAt: now,
          status: i % 10 == 0 ? ExpenseStatus.cancelled : ExpenseStatus.active,
        );
      });

      final bytes = await gen.generateSharedStatementPdf(
        flatName: 'Koramangala 4B',
        periodLabel: 'Dec 2026',
        expenses: expenses,
        members: members,
        balances: const [
          MemberOutstandingBalance(
            flatId: 'f1',
            memberId: 'm1',
            ledgerCreditPaise: 500000,
            ledgerDebitPaise: 250000,
            ledgerBalancePaise: 250000,
            settlementPaidPaise: 0,
            settlementReceivedPaise: 0,
            outstandingBalancePaise: 250000,
          ),
        ],
        settlements: [
          Settlement(
            id: 's1',
            flatId: 'f1',
            fromMemberId: 'm2',
            toMemberId: 'm1',
            amount: Money.fromPaise(10000),
            status: SettlementStatus.completed,
            paymentMethod: PaymentMethod.upi,
            initiatedAt: now,
            confirmedAt: now,
            createdBy: 'u2',
            createdAt: now,
            updatedAt: now,
          ),
        ],
        bills: [
          BillInstance(
            id: 'b1',
            recurringBillId: 'rb1',
            flatId: 'f1',
            billingMonth: now,
            expectedAmount: Money.fromPaise(119900),
            dueDate: now,
            status: BillInstanceStatus.pending,
            createdBy: 'u1',
            createdAt: now,
            updatedAt: now,
          ),
        ],
      );

      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
      expect(bytes.length, greaterThan(4000));
    });

    test('generates Personal and Analytics PDFs with populated data', () async {
      final personalBytes = await gen.generatePersonalStatementPdf(
        flatName: 'Koramangala 4B',
        memberName: 'Devant Pal',
        currentMemberId: 'm1',
        periodLabel: 'Dec 2026',
        transactions: [
          PersonalTransaction(
            id: 'pt1',
            flatId: 'f1',
            fromMemberId: 'm1',
            toMemberId: 'm2',
            amountPaise: 30000,
            description: 'Dinner split',
            status: PersonalTransactionStatus.recorded,
            occurredAt: now,
            createdBy: 'u1',
            createdAt: now,
            updatedAt: now,
          ),
        ],
        repayments: [
          PersonalRepayment(
            id: 'pr1',
            flatId: 'f1',
            fromMemberId: 'm2',
            toMemberId: 'm1',
            amountPaise: 30000,
            status: PersonalRepaymentStatus.recorded,
            occurredAt: now,
            createdBy: 'u2',
            createdAt: now,
            updatedAt: now,
          ),
        ],
        personalBalances: const [
          PersonalBalance(
            flatId: 'f1',
            memberId: 'm2',
            moneyGivenPaise: 30000,
            moneyReceivedPaise: 30000,
            balancePaise: 0,
          ),
        ],
        members: members,
      );
      expect(String.fromCharCodes(personalBytes.take(5)), '%PDF-');
    });
  });

  group('StatementShareService', () {
    test('keeps shared PDF file alive on disk for Android FileProvider', () async {
      final tempDir = await Directory.systemTemp.createTemp('fm_pdf_test_');
      addTearDown(() => tempDir.delete(recursive: true));

      final adapter = _FakeShareAdapter();
      final service = StatementShareService(
        adapter: adapter,
        tempDirProvider: () async => tempDir,
      );

      final res = await service.sharePdf(
        pdfBytes: Uint8List.fromList('%PDF-1.4\ntest'.codeUnits),
        fileName: 'test_statement.pdf',
        subject: 'Subject',
        text: 'Body',
      );

      expect(res.isSuccess, isTrue);
      expect(adapter.fileExistedAtShareTime, isTrue);
      expect(await File(adapter.lastSharedPath!).exists(), isTrue);
    });
  });

  group('FlatSettingsScreen', () {
    testWidgets('renders Flat Information, Members, and blocks sole OWNER leave', (tester) async {
      final now = DateTime.utc(2026, 12, 1);
      final flat = Flat(
        id: 'f1',
        name: "Devil's Room",
        status: FlatStatus.active,
        createdBy: 'u1',
        createdAt: now,
        updatedAt: now,
      );
      final members = [
        FlatMember(
          id: 'm1',
          flatId: 'f1',
          userId: 'u1',
          role: FlatRole.owner,
          status: MembershipStatus.active,
          joinedAt: now,
          fullName: 'Devant Pal',
        ),
        FlatMember(
          id: 'm2',
          flatId: 'f1',
          userId: 'u2',
          role: FlatRole.member,
          status: MembershipStatus.active,
          joinedAt: now,
          fullName: 'Rahul Sharma',
        ),
      ];
      final repo = _FakeMembersRepository(members);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateStreamProvider.overrideWith(
              (ref) => Stream.value(const AuthUser(id: 'u1', email: 'u1@test.com')),
            ),
            flatDetailProvider('f1').overrideWith((ref) async => flat),
            flatMembersProvider('f1').overrideWith((ref) async => members),
            membersRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(
            home: FlatSettingsScreen(flatId: 'f1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Flat Information'), findsOneWidget);
      expect(find.text("Devil's Room"), findsOneWidget);
      expect(find.text('Members (2)'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Leave Flat'), 200);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Leave Flat'));
      await tester.pumpAndSettle();

      expect(find.text('Ownership Transfer Required'), findsOneWidget);
      expect(repo.leftFlatCalled, isFalse);
    });

    testWidgets('MEMBER does not see Manage member or Remove Member controls', (tester) async {
      final now = DateTime.utc(2026, 12, 1);
      final flat = Flat(
        id: 'f1',
        name: "Devil's Room",
        status: FlatStatus.active,
        createdBy: 'u1',
        createdAt: now,
        updatedAt: now,
      );
      final members = [
        FlatMember(
          id: 'm1',
          flatId: 'f1',
          userId: 'u1',
          role: FlatRole.owner,
          status: MembershipStatus.active,
          joinedAt: now,
          fullName: 'Shreyansh Raj',
        ),
        FlatMember(
          id: 'm2',
          flatId: 'f1',
          userId: 'u2',
          role: FlatRole.member,
          status: MembershipStatus.active,
          joinedAt: now,
          fullName: 'Devant Pal',
        ),
      ];
      final repo = _FakeMembersRepository(members);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateStreamProvider.overrideWith(
              (ref) => Stream.value(const AuthUser(id: 'u2', email: 'u2@test.com')),
            ),
            flatDetailProvider('f1').overrideWith((ref) async => flat),
            flatMembersProvider('f1').overrideWith((ref) async => members),
            membersRepositoryProvider.overrideWithValue(repo),
          ],
          child: const MaterialApp(
            home: FlatSettingsScreen(flatId: 'f1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byTooltip('Manage member'), findsNothing);
      expect(find.byTooltip('Remove Member'), findsNothing);
    });
  });

  group('Phase 18 PDF Determinism & SharedLedgerScreen Cancel QA', () {
    test('generates deterministic PDFs for identical inputs and fixed generatedAt', () async {
      const gen = FlatReportsPdfGenerator();
      final fixedTime = DateTime.utc(2026, 12, 1, 10, 0);
      final members = [
        FlatMember(
          id: 'm1',
          flatId: 'f1',
          userId: 'u1',
          role: FlatRole.owner,
          status: MembershipStatus.active,
          joinedAt: fixedTime,
          fullName: 'Devant Pal',
        ),
      ];

      final a = await gen.generateAnalyticsReportPdf(
        flatName: 'Test Flat',
        periodLabel: '2026-12',
        expenses: const [],
        members: members,
        balances: const [],
        settlements: const [],
        personalTransactions: const [],
        personalRepayments: const [],
        bills: const [],
        currentMemberId: 'm1',
        generatedAt: fixedTime,
      );
      final b = await gen.generateAnalyticsReportPdf(
        flatName: 'Test Flat',
        periodLabel: '2026-12',
        expenses: const [],
        members: members,
        balances: const [],
        settlements: const [],
        personalTransactions: const [],
        personalRepayments: const [],
        bills: const [],
        currentMemberId: 'm1',
        generatedAt: fixedTime,
      );

      expect(a.length, b.length);
      expect(a.sublist(0, 4500), equals(b.sublist(0, 4500)));
    });

    testWidgets('OWNER sees Cancel Transaction and can submit cancellation reason', (tester) async {
      final now = DateTime.utc(2026, 12, 1);
      final members = [
        FlatMember(
          id: 'm1',
          flatId: 'f1',
          userId: 'u1',
          role: FlatRole.owner,
          status: MembershipStatus.active,
          joinedAt: now,
          fullName: 'Devant Pal',
        ),
      ];
      final expenses = [
        Expense(
          id: 'e1',
          flatId: 'f1',
          createdBy: 'u1',
          payerMemberId: 'm1',
          amount: Money.fromPaise(25000),
          description: 'Duplicate WiFi',
          category: ExpenseCategory.wifi,
          occurredAt: now,
          createdAt: now,
          updatedAt: now,
          status: ExpenseStatus.active,
        ),
      ];
      final fakeExpRepo = _FakeCancelExpensesRepository(expenses);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateStreamProvider.overrideWith(
              (ref) => Stream.value(const AuthUser(id: 'u1', email: 'u1@test.com')),
            ),
            flatMembersProvider('f1').overrideWith((ref) async => members),
            flatExpensesProvider('f1').overrideWith((ref) async => expenses),
            expensesRepositoryProvider.overrideWithValue(fakeExpRepo),
          ],
          child: const MaterialApp(
            home: SharedLedgerScreen(flatId: 'f1'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Duplicate WiFi'));
      await tester.pumpAndSettle();

      expect(find.text('Cancel Transaction'), findsOneWidget);
      await tester.tap(find.text('Cancel Transaction'));
      await tester.pumpAndSettle();

      expect(find.text('Keep'), findsOneWidget);
      await tester.enterText(find.byType(TextField).last, 'Entered twice');
      await tester.tap(find.widgetWithText(FilledButton, 'Cancel Transaction'));
      await tester.pumpAndSettle();

      expect(fakeExpRepo.cancelledId, 'e1');
      expect(fakeExpRepo.cancelledReason, 'Entered twice');
    });
  });
}

class _FakeCancelExpensesRepository implements ExpensesRepository {
  _FakeCancelExpensesRepository(this.expenses);
  final List<Expense> expenses;
  String? cancelledId;
  String? cancelledReason;

  @override
  Future<Result<void>> cancelExpense({required String expenseId, String? reason}) async {
    cancelledId = expenseId;
    cancelledReason = reason;
    return const Success<void>(null);
  }

  @override
  Future<Result<List<Expense>>> getFlatExpenses(String flatId) async => Success(expenses);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

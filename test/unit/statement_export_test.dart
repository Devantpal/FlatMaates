import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/features/expenses/domain/expense_draft_models.dart';
import 'package:flatmaates/features/members/domain/membership_models.dart';
import 'package:flatmaates/features/statements/domain/canonical_statement_dto.dart';
import 'package:flatmaates/features/statements/domain/monthly_statement_models.dart';
import 'package:flatmaates/features/statements/export/monthly_statement_pdf_generator.dart';
import 'package:flatmaates/features/statements/export/statement_share_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';

class _FakeShareAdapter implements PdfShareAdapter {
  ShareResultStatus nextStatus = ShareResultStatus.success;
  Completer<void>? gate;
  int callCount = 0;
  String? lastFilePath;
  bool fileExistedDuringCall = false;

  @override
  Future<ShareResultStatus> shareFile({
    required String filePath,
    required String fileName,
    required String subject,
    required String text,
  }) async {
    callCount++;
    lastFilePath = filePath;
    fileExistedDuringCall = await File(filePath).exists();
    if (gate != null) {
      await gate!.future;
    }
    return nextStatus;
  }
}

MonthlyStatementDetail _sampleDetail({
  StatementStatus status = StatementStatus.finalized,
  bool zeroExpense = false,
}) {
  final nov = BillingMonth.of(2026, 11);
  final stmt = MonthlyStatement(
    id: 'stmt-uuid-1234',
    flatId: 'flat-1',
    billingMonth: nov,
    periodStartAt: nov.periodStartUtc,
    periodEndAt: nov.periodEndUtc,
    status: status,
    generatedAt: DateTime.utc(2026, 12, 1, 10, 0),
    generatedBy: 'u-owner',
    finalizedAt:
        status.isFinalized ? DateTime.utc(2026, 12, 1, 12, 30) : null,
    finalizedBy: status.isFinalized ? 'u-owner' : null,
    totalExpensePaise: zeroExpense ? 0 : 1245000,
    totalCreditsPaise: zeroExpense ? 0 : 1245000,
    totalDebitsPaise: zeroExpense ? 0 : 1245000,
    totalCompletedSettlementPaise: zeroExpense ? 0 : 820000,
    totalPendingSettlementPaise: zeroExpense ? 0 : 100000,
    totalCancelledSettlementPaise: 0,
    closingNetBalancePaise: 0,
  );

  if (zeroExpense) {
    return MonthlyStatementDetail(
      statement: stmt,
      categories: const [],
      members: const [],
    );
  }

  return MonthlyStatementDetail(
    statement: stmt,
    categories: [
      StatementCategorySummary(
        id: 'cat-1',
        statementId: stmt.id,
        flatId: 'flat-1',
        category: ExpenseCategory.rent,
        totalPaise: 800000,
        expenseCount: 1,
      ),
      StatementCategorySummary(
        id: 'cat-2',
        statementId: stmt.id,
        flatId: 'flat-1',
        category: ExpenseCategory.electricity,
        totalPaise: 445000,
        expenseCount: 1,
      ),
    ],
    members: [
      StatementMemberSummary(
        id: 'mem-1',
        statementId: stmt.id,
        flatId: 'flat-1',
        memberId: 'm-owner',
        totalPaidPaise: 1245000,
        totalSharePaise: 622500,
        netPositionPaise: 622500,
        settlementPaidPaise: 0,
        settlementReceivedPaise: 820000,
        closingOutstandingPaise: -197500,
      ),
      StatementMemberSummary(
        id: 'mem-2',
        statementId: stmt.id,
        flatId: 'flat-1',
        memberId: 'm-member',
        totalPaidPaise: 0,
        totalSharePaise: 622500,
        netPositionPaise: -622500,
        settlementPaidPaise: 820000,
        settlementReceivedPaise: 0,
        closingOutstandingPaise: 197500,
      ),
    ],
  );
}

List<FlatMember> _sampleMembers() => [
      FlatMember(
        id: 'm-owner',
        flatId: 'flat-1',
        userId: 'u-owner',
        role: FlatRole.owner,
        status: MembershipStatus.active,
        joinedAt: DateTime.utc(2026, 1, 1),
        fullName: 'Owner B',
      ),
      FlatMember(
        id: 'm-member',
        flatId: 'flat-1',
        userId: 'u-member',
        role: FlatRole.member,
        status: MembershipStatus.active,
        joinedAt: DateTime.utc(2026, 1, 1),
        fullName: 'Member A',
      ),
    ];

void main() {
  group('StatementFormatters & CanonicalStatementDto', () {
    test('formats integer paise deterministically without floating point', () {
      expect(StatementFormatters.formatInr(123456), '₹1,234.56');
      expect(StatementFormatters.formatInr(1245000), '₹12,450.00');
      expect(StatementFormatters.formatInr(0), '₹0.00');
      expect(StatementFormatters.formatInr(-40000), '-₹400.00');
      expect(
        StatementFormatters.formatPeriodRange(
          DateTime.utc(2026, 11, 1),
          DateTime.utc(2026, 12, 1),
        ),
        '01 Nov 2026 - 30 Nov 2026',
      );
    });

    test('FINALIZED + active member maps DTO cleanly preserving all paise', () {
      final members = _sampleMembers();
      final res = CanonicalStatementDto.fromFinalizedDetail(
        detail: _sampleDetail(),
        flatName: 'Skyline 402',
        members: members,
        actorMember: members[1], // ordinary active MEMBER
      );

      expect(res.isSuccess, isTrue);
      final dto = res.valueOrNull!;
      expect(dto.statementId, 'stmt-uuid-1234');
      expect(dto.flatName, 'Skyline 402');
      expect(dto.totalExpensePaise, 1245000);
      expect(dto.totalCompletedSettlementPaise, 820000);
      expect(dto.totalPendingSettlementPaise, 100000);
      expect(dto.categories.length, 2);
      expect(dto.categories.first.amountPaise, 800000);
      expect(dto.members.length, 2);
      expect(dto.members.first.displayName, 'Member A');
    });

    test('DRAFT export is blocked for MEMBER and OWNER', () {
      final members = _sampleMembers();
      final draftDetail = _sampleDetail(status: StatementStatus.draft);

      final memberRes = CanonicalStatementDto.fromFinalizedDetail(
        detail: draftDetail,
        flatName: 'Skyline 402',
        members: members,
        actorMember: members[1],
      );
      expect(memberRes.isFailure, isTrue);
      expect(memberRes.failureOrNull, isA<AuthorizationError>());

      final ownerRes = CanonicalStatementDto.fromFinalizedDetail(
        detail: draftDetail,
        flatName: 'Skyline 402',
        members: members,
        actorMember: members[0],
      );
      expect(ownerRes.isFailure, isTrue);
      expect(ownerRes.failureOrNull, isA<AuthorizationError>());
    });

    test('inactive or cross-tenant member is blocked from export', () {
      final members = _sampleMembers();
      final leftMember = FlatMember(
        id: 'm-left',
        flatId: 'flat-1',
        userId: 'u-left',
        role: FlatRole.member,
        status: MembershipStatus.left,
        joinedAt: DateTime.utc(2026, 1, 1),
        leftAt: DateTime.utc(2026, 2, 1),
        fullName: 'Left Member',
      );
      final otherFlatMember = FlatMember(
        id: 'm-other',
        flatId: 'flat-2',
        userId: 'u-other',
        role: FlatRole.owner,
        status: MembershipStatus.active,
        joinedAt: DateTime.utc(2026, 1, 1),
        fullName: 'Other Owner',
      );

      expect(
        CanonicalStatementDto.fromFinalizedDetail(
          detail: _sampleDetail(),
          flatName: 'Skyline 402',
          members: members,
          actorMember: leftMember,
        ).failureOrNull,
        isA<AuthorizationError>(),
      );

      expect(
        CanonicalStatementDto.fromFinalizedDetail(
          detail: _sampleDetail(),
          flatName: 'Skyline 402',
          members: members,
          actorMember: otherFlatMember,
        ).failureOrNull,
        isA<AuthorizationError>(),
      );
    });
  });

  group('MonthlyStatementPdfGenerator', () {
    const generator = MonthlyStatementPdfGenerator();

    test('generates non-empty valid PDF bytes for finalized statement', () async {
      final members = _sampleMembers();
      final dto = CanonicalStatementDto.fromFinalizedDetail(
        detail: _sampleDetail(),
        flatName: 'Skyline 402',
        members: members,
        actorMember: members[0],
      ).valueOrNull!;

      final bytes = await generator.generate(dto);
      expect(bytes, isNotEmpty);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });

    test('supports zero-expense finalized statement cleanly', () async {
      final members = _sampleMembers();
      final dto = CanonicalStatementDto.fromFinalizedDetail(
        detail: _sampleDetail(zeroExpense: true),
        flatName: 'Skyline 402',
        members: members,
        actorMember: members[0],
      ).valueOrNull!;

      final bytes = await generator.generate(dto);
      expect(bytes, isNotEmpty);
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });
  });

  group('StatementShareService', () {
    test('writes temp file in flatmaates_pdfs cache and keeps it available for Android FileProvider', () async {
      final tempDir = await Directory.systemTemp.createTemp('flatmaates_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final adapter = _FakeShareAdapter();
      final service = StatementShareService(
        adapter: adapter,
        tempDirProvider: () async => tempDir,
      );

      final res = await service.sharePdf(
        pdfBytes: Uint8List.fromList([1, 2, 3, 4]),
        fileName: 'statement_2026_11.pdf',
        subject: 'Statement',
        text: 'Body',
      );

      expect(res.isSuccess, isTrue);
      expect(adapter.callCount, 1);
      expect(adapter.fileExistedDuringCall, isTrue);
      expect(await File(adapter.lastFilePath!).exists(), isTrue);
    });

    test('handles missing share target (unavailable) gracefully', () async {
      final tempDir = await Directory.systemTemp.createTemp('flatmaates_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final adapter = _FakeShareAdapter()
        ..nextStatus = ShareResultStatus.unavailable;
      final service = StatementShareService(
        adapter: adapter,
        tempDirProvider: () async => tempDir,
      );

      final res = await service.sharePdf(
        pdfBytes: Uint8List.fromList([1, 2, 3]),
        fileName: 'statement.pdf',
        subject: 'Subject',
        text: 'Text',
      );

      expect(res.isFailure, isTrue);
      expect(res.failureOrNull, isA<UnknownError>());
    });

    test('handles temp directory failure and duplicate share prevention', () async {
      final failingService = StatementShareService(
        adapter: _FakeShareAdapter(),
        tempDirProvider: () async => throw const FileSystemException('Disk full'),
      );

      final failRes = await failingService.sharePdf(
        pdfBytes: Uint8List.fromList([1, 2, 3]),
        fileName: 'statement.pdf',
        subject: 'Subject',
        text: 'Text',
      );
      expect(failRes.isFailure, isTrue);

      final tempDir = await Directory.systemTemp.createTemp('flatmaates_dup_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final gate = Completer<void>();
      final slowAdapter = _FakeShareAdapter()..gate = gate;
      final service = StatementShareService(
        adapter: slowAdapter,
        tempDirProvider: () async => tempDir,
      );

      final firstFuture = service.sharePdf(
        pdfBytes: Uint8List.fromList([1, 2, 3]),
        fileName: 'statement.pdf',
        subject: 'Subject',
        text: 'Text',
      );
      await Future<void>.delayed(Duration.zero);

      final secondRes = await service.sharePdf(
        pdfBytes: Uint8List.fromList([1, 2, 3]),
        fileName: 'statement.pdf',
        subject: 'Subject',
        text: 'Text',
      );
      expect(secondRes.isFailure, isTrue);
      expect(secondRes.failureOrNull, isA<ValidationError>());

      gate.complete();
      expect((await firstFuture).isSuccess, isTrue);
    });
  });
}

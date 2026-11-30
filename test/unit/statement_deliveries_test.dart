import 'dart:io';

import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/members/domain/membership_models.dart';
import 'package:flatmaates/features/statements/data/statement_deliveries_repository.dart';
import 'package:flatmaates/features/statements/domain/monthly_statement_models.dart';
import 'package:flatmaates/features/statements/domain/statement_delivery.dart';
import 'package:flatmaates/features/statements/export/statement_share_service.dart';
import 'package:flatmaates/features/statements/presentation/monthly_statements_provider.dart';
import 'package:flatmaates/features/statements/presentation/statement_deliveries_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:share_plus/share_plus.dart';

class _InMemoryDeliveriesRepo implements StatementDeliveriesRepository {
  final List<StatementDelivery> items = [];
  int _seq = 0;

  @override
  Future<Result<List<StatementDelivery>>> getHistory(String statementId) async {
    final list = items
        .where((d) => d.statementId == statementId)
        .toList()
      ..sort((a, b) => b.attemptedAt.compareTo(a.attemptedAt));
    return Success<List<StatementDelivery>>(list);
  }

  @override
  Future<Result<String>> createAttempt({
    required String statementId,
    required StatementDeliveryChannel channel,
    String? recipient,
    String? subject,
  }) async {
    _seq++;
    final now = DateTime.utc(2026, 12, 1, 10, _seq);
    final id = 'del-$_seq';
    items.add(
      StatementDelivery(
        id: id,
        statementId: statementId,
        flatId: 'flat-1',
        memberId: 'm-1',
        channel: channel,
        status: StatementDeliveryStatus.prepared,
        recipient: channel.isShare ? null : recipient,
        subject: subject,
        attemptedAt: now,
        createdAt: now,
        updatedAt: now,
      ),
    );
    return Success<String>(id);
  }

  @override
  Future<Result<StatementDelivery>> markShared(String deliveryId) async =>
      _transition(deliveryId, StatementDeliveryStatus.shared);

  @override
  Future<Result<StatementDelivery>> markSent({
    required String deliveryId,
    String? externalReference,
  }) async =>
      _transition(
        deliveryId,
        StatementDeliveryStatus.sent,
        externalReference: externalReference,
      );

  @override
  Future<Result<StatementDelivery>> markFailed({
    required String deliveryId,
    String? failureCode,
    required String failureMessage,
  }) async =>
      _transition(
        deliveryId,
        StatementDeliveryStatus.failed,
        failureCode: failureCode,
        failureMessage: failureMessage,
      );

  @override
  Future<Result<StatementDelivery>> sendEmail({
    required String statementId,
    required String recipientEmail,
    String? idempotencyKey,
  }) =>
      throw UnimplementedError();

  Result<StatementDelivery> _transition(
    String deliveryId,
    StatementDeliveryStatus target, {
    String? externalReference,
    String? failureCode,
    String? failureMessage,
  }) {
    final idx = items.indexWhere((d) => d.id == deliveryId);
    if (idx < 0) {
      return const Failure<StatementDelivery>(
        ValidationError(
          userMessage: 'Delivery not found.',
          developerMessage: 'Missing deliveryId',
        ),
      );
    }
    final old = items[idx];
    final check = StatementDeliveryValidators.validateTransition(
      channel: old.channel,
      from: old.status,
      to: target,
    );
    if (check.isFailure) return Failure<StatementDelivery>(check.failureOrNull!);

    final updated = StatementDelivery(
      id: old.id,
      statementId: old.statementId,
      flatId: old.flatId,
      memberId: old.memberId,
      channel: old.channel,
      status: target,
      recipient: old.recipient,
      subject: old.subject,
      externalReference: externalReference,
      failureCode: failureCode,
      failureMessage: failureMessage,
      attemptedAt: old.attemptedAt,
      deliveredAt: (target.isShared || target.isSent)
          ? DateTime.utc(2026, 12, 1, 10, 59)
          : null,
      createdAt: old.createdAt,
      updatedAt: DateTime.utc(2026, 12, 1, 10, 59),
    );
    items[idx] = updated;
    return Success<StatementDelivery>(updated);
  }
}

class _FakeShareAdapter implements PdfShareAdapter {
  ShareResultStatus nextStatus = ShareResultStatus.success;

  @override
  Future<ShareResultStatus> shareFile({
    required String filePath,
    required String fileName,
    required String subject,
    required String text,
  }) async =>
      nextStatus;
}

MonthlyStatementDetail _sampleDetail({
  StatementStatus status = StatementStatus.finalized,
}) {
  final nov = BillingMonth.of(2026, 11);
  return MonthlyStatementDetail(
    statement: MonthlyStatement(
      id: 'stmt-1',
      flatId: 'flat-1',
      billingMonth: nov,
      periodStartAt: nov.periodStartUtc,
      periodEndAt: nov.periodEndUtc,
      status: status,
      generatedAt: DateTime.utc(2026, 12, 1),
      generatedBy: 'u-1',
      finalizedAt: status.isFinalized ? DateTime.utc(2026, 12, 1, 12) : null,
      finalizedBy: status.isFinalized ? 'u-1' : null,
      totalExpensePaise: 0,
      totalCreditsPaise: 0,
      totalDebitsPaise: 0,
      totalCompletedSettlementPaise: 0,
      totalPendingSettlementPaise: 0,
      totalCancelledSettlementPaise: 0,
      closingNetBalancePaise: 0,
    ),
    categories: const [],
    members: const [],
  );
}

FlatMember _member({String flatId = 'flat-1'}) => FlatMember(
      id: 'm-1',
      flatId: flatId,
      userId: 'u-1',
      role: FlatRole.owner,
      status: MembershipStatus.active,
      joinedAt: DateTime.utc(2026, 1, 1),
      fullName: 'Owner',
    );

void main() {
  group('StatementDelivery model & lifecycle', () {
    test('parses enums, JSON, and privacy-safe recipient labels', () {
      final parsed = StatementDelivery.fromJson({
        'id': 'del-1',
        'statement_id': 'stmt-1',
        'flat_id': 'flat-1',
        'member_id': 'm-1',
        'channel': 'SHARE',
        'status': 'SHARED',
        'recipient': null,
        'subject': 'Statement 2026-11',
        'attempted_at': '2026-12-01T10:00:00Z',
        'delivered_at': '2026-12-01T10:01:00Z',
        'created_at': '2026-12-01T10:00:00Z',
        'updated_at': '2026-12-01T10:01:00Z',
      });
      expect(parsed.isSuccess, isTrue);
      final d = parsed.valueOrNull!;
      expect(d.channel, StatementDeliveryChannel.share);
      expect(d.status, StatementDeliveryStatus.shared);
      expect(d.displayRecipient, 'System Share Sheet');
      expect(d.recipient, isNull);
    });

    test('enforces valid lifecycle transitions and rejects invalid ones', () {
      expect(
        StatementDeliveryValidators.validateTransition(
          channel: StatementDeliveryChannel.share,
          from: StatementDeliveryStatus.prepared,
          to: StatementDeliveryStatus.shared,
        ).isSuccess,
        isTrue,
      );
      expect(
        StatementDeliveryValidators.validateTransition(
          channel: StatementDeliveryChannel.email,
          from: StatementDeliveryStatus.prepared,
          to: StatementDeliveryStatus.sent,
        ).isSuccess,
        isTrue,
      );
      expect(
        StatementDeliveryValidators.validateTransition(
          channel: StatementDeliveryChannel.email,
          from: StatementDeliveryStatus.failed,
          to: StatementDeliveryStatus.sent,
        ).isFailure,
        isTrue,
      );
      expect(
        StatementDeliveryValidators.validateTransition(
          channel: StatementDeliveryChannel.share,
          from: StatementDeliveryStatus.prepared,
          to: StatementDeliveryStatus.sent,
        ).isFailure,
        isTrue,
      );
    });

    test('retry creates a new attempt and preserves failed history', () async {
      final repo = _InMemoryDeliveriesRepo();
      final a1 = (await repo.createAttempt(
        statementId: 'stmt-1',
        channel: StatementDeliveryChannel.email,
        recipient: 'user@example.com',
      ))
          .valueOrNull!;
      await repo.markFailed(
        deliveryId: a1,
        failureCode: 'SMTP_ERROR',
        failureMessage: 'SMTP unavailable',
      );

      final a2 = (await repo.createAttempt(
        statementId: 'stmt-1',
        channel: StatementDeliveryChannel.email,
        recipient: 'user@example.com',
      ))
          .valueOrNull!;
      await repo.markSent(deliveryId: a2, externalReference: 'msg-1');

      final history = (await repo.getHistory('stmt-1')).valueOrNull!;
      expect(history.length, 2);
      expect(history[0].status, StatementDeliveryStatus.sent);
      expect(history[1].status, StatementDeliveryStatus.failed);
    });
  });

  group('Export & Share delivery tracking', () {
    test('records SHARED on share success and FAILED on share failure', () async {
      final tempDir = await Directory.systemTemp.createTemp('flatmaates_del_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final repo = _InMemoryDeliveriesRepo();
      final adapter = _FakeShareAdapter();
      final shareService = StatementShareService(
        adapter: adapter,
        tempDirProvider: () async => tempDir,
      );

      final container = ProviderContainer(
        overrides: [
          statementDeliveriesRepositoryProvider.overrideWithValue(repo),
          statementShareServiceProvider.overrideWithValue(shareService),
        ],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(monthlyStatementsControllerProvider.notifier);
      final actor = _member();

      // Share succeeds -> SHARED
      final ok = await ctrl.exportAndShareStatement(
        detail: _sampleDetail(),
        flatName: 'Skyline',
        members: [actor],
        actorMember: actor,
      );
      expect(ok, isTrue);
      expect(repo.items.last.status, StatementDeliveryStatus.shared);
      expect(repo.items.last.recipient, isNull);

      // Share unavailable -> FAILED
      adapter.nextStatus = ShareResultStatus.unavailable;
      final fail = await ctrl.exportAndShareStatement(
        detail: _sampleDetail(),
        flatName: 'Skyline',
        members: [actor],
        actorMember: actor,
      );
      expect(fail, isFalse);
      expect(repo.items.length, 2);
      expect(repo.items.last.status, StatementDeliveryStatus.failed);
    });

    test('blocks DRAFT and cross-tenant delivery attempts', () async {
      final repo = _InMemoryDeliveriesRepo();
      final container = ProviderContainer(
        overrides: [
          statementDeliveriesRepositoryProvider.overrideWithValue(repo),
        ],
      );
      addTearDown(container.dispose);

      final ctrl = container.read(monthlyStatementsControllerProvider.notifier);
      final actor = _member();

      final draftOk = await ctrl.exportAndShareStatement(
        detail: _sampleDetail(status: StatementStatus.draft),
        flatName: 'Skyline',
        members: [actor],
        actorMember: actor,
      );
      expect(draftOk, isFalse);
      expect(repo.items, isEmpty);

      final crossTenantOk = await ctrl.exportAndShareStatement(
        detail: _sampleDetail(),
        flatName: 'Skyline',
        members: [_member(flatId: 'flat-2')],
        actorMember: _member(flatId: 'flat-2'),
      );
      expect(crossTenantOk, isFalse);
      expect(repo.items, isEmpty);
    });
  });
}

import 'dart:async';

import 'package:flatmaates/core/security/app_lock_gate.dart';
import 'package:flatmaates/core/security/app_lock_service.dart';
import 'package:flatmaates/features/auth/domain/auth_user.dart';
import 'package:flatmaates/features/auth/presentation/auth_providers.dart';
import 'package:flatmaates/features/expense_detection/domain/payment_notification_parser.dart';
import 'package:flatmaates/features/members/domain/membership_models.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_counterparty_calculator.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_repayment.dart';
import 'package:flatmaates/features/personal_ledger/domain/personal_transaction.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeBiometricLockService implements BiometricLockService {
  _FakeBiometricLockService({
    this.authResult = true,
  });

  final bool supported = true;
  bool enabled = true;
  bool authResult;
  int authCalls = 0;

  @override
  Future<bool> authenticate({required String reason}) async {
    authCalls++;
    return authResult;
  }

  @override
  Future<bool> isAppLockEnabled(String userId) async => enabled;

  @override
  Future<bool> isDeviceSupported() async => supported;

  @override
  Future<void> setAppLockEnabled(String userId, bool enabled) async {
    this.enabled = enabled;
  }
}

class _FakeAuthController extends AuthController {
  _FakeAuthController(this._loading);
  final bool _loading;

  @override
  AuthActionState build() => AuthActionState(isLoading: _loading);
}

void main() {
  group('Phase 19 Detection Engine Precision', () {
    test('extracts ₹400.00 from SBI debit SMS without picking up UPI Ref', () {
      final res = PaymentNotificationParser.parseRaw(
        packageName: 'com.google.android.apps.messaging',
        title: 'VK-SBIUPI',
        text: 'Dear UPI user A/C X1234 debited by 400.00 on date 02Dec26 trf to DEVANT PAL Refno 633622135084.',
      );

      expect(res.isRejected, isFalse);
      expect(res.isDisplayableCandidate, isTrue);
      expect(res.amountPaise, 40000);
      expect(res.direction, PaymentDirection.outgoing);
      expect(res.effectiveSourceLabel, 'SBI');
      expect(res.merchantOrPayee, 'DEVANT PAL');
      expect(res.transactionRef, '633622135084');
      expect(res.confidenceScore, greaterThanOrEqualTo(80));
    });

    test('extracts ₹500.00 from SBI credit SMS', () {
      final res = PaymentNotificationParser.parseRaw(
        packageName: 'com.google.android.apps.messaging',
        title: 'VK-SBIUPI',
        text: 'A/C X1234 credited with 500.00 from RAHUL SHARMA Refno 998877665544.',
      );

      expect(res.isRejected, isFalse);
      expect(res.amountPaise, 50000);
      expect(res.direction, PaymentDirection.incoming);
      expect(res.transactionRef, '998877665544');
    });

    test('rejects Truecaller and unknown packages', () {
      final truecaller = PaymentNotificationParser.parseRaw(
        packageName: 'com.truecaller',
        title: 'Truecaller',
        text: 'Paid ₹500 to Unknown via UPI',
      );
      expect(truecaller.isRejected, isTrue);
      expect(truecaller.isDisplayableCandidate, isFalse);

      final unknown = PaymentNotificationParser.parseRaw(
        packageName: 'com.random.weather',
        title: 'Weather Alert',
        text: 'Paid ₹200 rain alert',
      );
      expect(unknown.isRejected, isTrue);
    });

    test('rejects promotional payment messages and reminders', () {
      final promo = PaymentNotificationParser.parseRaw(
        packageName: 'com.google.android.apps.messaging',
        title: 'HDFC Bank',
        text: 'Your account is eligible for payment offers up to ₹5000!',
      );
      expect(promo.isRejected, isTrue);

      final reminder = PaymentNotificationParser.parseRaw(
        packageName: 'com.google.android.apps.messaging',
        title: 'BESCOM',
        text: 'Your bill payment reminder of ₹1200 is due soon.',
      );
      expect(reminder.isRejected, isTrue);
    });

    test('distinguishes Blinkit payment from Blinkit order confirmation', () {
      final paid = PaymentNotificationParser.parseRaw(
        packageName: 'com.grofers.customerapp',
        title: 'Payment successful',
        text: 'Payment of ₹350 to Blinkit was successful',
      );
      expect(paid.isRejected, isFalse);
      expect(paid.amountPaise, 35000);
      expect(paid.direction, PaymentDirection.outgoing);

      final orderOnly = PaymentNotificationParser.parseRaw(
        packageName: 'com.grofers.customerapp',
        title: 'Order confirmed',
        text: 'Your Blinkit order is confirmed and being packed',
      );
      expect(orderOnly.isRejected, isTrue);
    });

    test('classifies Refund ₹250 credited as incoming CREDIT', () {
      final refund = PaymentNotificationParser.parseRaw(
        packageName: 'com.grofers.customerapp',
        title: 'Refund processed',
        text: 'Refund ₹250 credited to your source account',
      );
      expect(refund.isRejected, isFalse);
      expect(refund.isRefund, isTrue);
      expect(refund.direction, PaymentDirection.incoming);
      expect(refund.amountPaise, 25000);
    });

    test('deduplicates bank SMS and UPI app notification with same reference', () {
      final now = DateTime.utc(2026, 12, 2, 10, 0);
      final bankSms = PaymentNotificationParser.parseRaw(
        packageName: 'com.google.android.apps.messaging',
        title: 'SBI',
        text: 'A/C debited by 400.00 trf to DEVANT PAL Refno 633622135084',
      );
      final upiApp = PaymentNotificationParser.parseRaw(
        packageName: 'com.google.android.apps.nbu.paisa.user',
        title: 'Paid to DEVANT PAL',
        text: '₹400.00 paid via UPI Ref: 633622135084',
      );

      expect(
        bankSms.logicalFingerprint(now),
        equals(upiApp.logicalFingerprint(now)),
      );
    });
  });

  group('Phase 19 Personal Per-Counterparty Accounting', () {
    final now = DateTime.utc(2026, 12, 2);
    final members = [
      FlatMember(
        id: 'm-me',
        flatId: 'f1',
        userId: 'u-me',
        role: FlatRole.owner,
        status: MembershipStatus.active,
        joinedAt: now,
        fullName: 'Devant Pal',
      ),
      FlatMember(
        id: 'm-rahul',
        flatId: 'f1',
        userId: 'u-rahul',
        role: FlatRole.member,
        status: MembershipStatus.active,
        joinedAt: now,
        fullName: 'Rahul Sharma',
      ),
      FlatMember(
        id: 'm-amit',
        flatId: 'f1',
        userId: 'u-amit',
        role: FlatRole.member,
        status: MembershipStatus.active,
        joinedAt: now,
        fullName: 'Amit Kumar',
      ),
    ];

    test('keeps You -> Rahul ₹250 and Amit -> You ₹250 separate (no cross-netting)', () {
      final overview = PersonalCounterpartyCalculator.compute(
        currentMemberId: 'm-me',
        roommates: members.where((m) => m.id != 'm-me').toList(),
        transactions: [
          PersonalTransaction(
            id: 't1',
            flatId: 'f1',
            fromMemberId: 'm-me',
            toMemberId: 'm-rahul',
            amountPaise: 25000,
            description: 'Coffee',
            status: PersonalTransactionStatus.recorded,
            occurredAt: now,
            createdBy: 'u-me',
            createdAt: now,
            updatedAt: now,
          ),
          PersonalTransaction(
            id: 't2',
            flatId: 'f1',
            fromMemberId: 'm-amit',
            toMemberId: 'm-me',
            amountPaise: 25000,
            description: 'Cab',
            status: PersonalTransactionStatus.recorded,
            occurredAt: now,
            createdBy: 'u-amit',
            createdAt: now,
            updatedAt: now,
          ),
        ],
        repayments: const [],
      );

      expect(overview.totalGivenPaise, 25000);
      expect(overview.totalReceivedPaise, 25000);
      expect(overview.totalOwedToMePaise, 25000);
      expect(overview.totalIOwePaise, 25000);
      expect(overview.netPositionPaise, 0);
      expect(
        overview.counterparties.firstWhere((c) => c.member.id == 'm-rahul').netBalancePaise,
        25000,
      );
      expect(
        overview.counterparties.firstWhere((c) => c.member.id == 'm-amit').netBalancePaise,
        -25000,
      );
    });

    test('repayment reduces counterparty obligation to 0 without mutating transaction', () {
      final overview = PersonalCounterpartyCalculator.compute(
        currentMemberId: 'm-me',
        roommates: members.where((m) => m.id != 'm-me').toList(),
        transactions: [
          PersonalTransaction(
            id: 't1',
            flatId: 'f1',
            fromMemberId: 'm-me',
            toMemberId: 'm-rahul',
            amountPaise: 25000,
            status: PersonalTransactionStatus.recorded,
            occurredAt: now,
            createdBy: 'u-me',
            createdAt: now,
            updatedAt: now,
          ),
        ],
        repayments: [
          PersonalRepayment(
            id: 'r1',
            flatId: 'f1',
            fromMemberId: 'm-rahul',
            toMemberId: 'm-me',
            amountPaise: 25000,
            status: PersonalRepaymentStatus.recorded,
            occurredAt: now,
            createdBy: 'u-rahul',
            createdAt: now,
            updatedAt: now,
          ),
        ],
      );

      expect(
        overview.counterparties.firstWhere((c) => c.member.id == 'm-rahul').netBalancePaise,
        0,
      );
      expect(overview.totalOwedToMePaise, 0);
    });

    test('cancelled transaction is excluded from balances while entryCount preserves visibility', () {
      final overview = PersonalCounterpartyCalculator.compute(
        currentMemberId: 'm-me',
        roommates: members.where((m) => m.id != 'm-me').toList(),
        transactions: [
          PersonalTransaction(
            id: 't1',
            flatId: 'f1',
            fromMemberId: 'm-me',
            toMemberId: 'm-rahul',
            amountPaise: 25000,
            status: PersonalTransactionStatus.cancelled,
            occurredAt: now,
            createdBy: 'u-me',
            createdAt: now,
            updatedAt: now,
          ),
        ],
        repayments: const [],
      );

      final rahul = overview.counterparties.firstWhere((c) => c.member.id == 'm-rahul');
      expect(rahul.netBalancePaise, 0);
      expect(rahul.entryCount, 1);
    });
  });

  group('Phase 19 Automatic Biometric App Entry', () {
    testWidgets('cold launch auto-triggers biometric prompt and unlocks on success', (tester) async {
      final svc = _FakeBiometricLockService(authResult: true);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateStreamProvider.overrideWith(
              (ref) => Stream.value(const AuthUser(id: 'u1', email: 'u1@test.com')),
            ),
            authControllerProvider.overrideWith(() => _FakeAuthController(false)),
            biometricLockServiceProvider.overrideWithValue(svc),
          ],
          child: const MaterialApp(
            home: AppLockGate(child: Scaffold(body: Text('Dashboard Content'))),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(svc.authCalls, 1);
      expect(find.text('Dashboard Content'), findsOneWidget);
      expect(find.text('FlatMaates Locked'), findsNothing);
    });

    testWidgets('cancelled biometric keeps app locked with Unlock retry button', (tester) async {
      final svc = _FakeBiometricLockService(authResult: false);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateStreamProvider.overrideWith(
              (ref) => Stream.value(const AuthUser(id: 'u1', email: 'u1@test.com')),
            ),
            authControllerProvider.overrideWith(() => _FakeAuthController(false)),
            biometricLockServiceProvider.overrideWithValue(svc),
          ],
          child: const MaterialApp(
            home: AppLockGate(child: Scaffold(body: Text('Dashboard Content'))),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(svc.authCalls, 1);
      expect(find.text('FlatMaates Locked'), findsOneWidget);
      expect(find.text('Unlock'), findsOneWidget);
    });

    testWidgets('does not trigger biometric prompt while OAuth/auth is loading', (tester) async {
      final svc = _FakeBiometricLockService(authResult: true);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateStreamProvider.overrideWith(
              (ref) => Stream.value(const AuthUser(id: 'u1', email: 'u1@test.com')),
            ),
            authControllerProvider.overrideWith(() => _FakeAuthController(true)),
            biometricLockServiceProvider.overrideWithValue(svc),
          ],
          child: const MaterialApp(
            home: AppLockGate(child: Scaffold(body: Text('Dashboard Content'))),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(svc.authCalls, 0);
      expect(find.text('FlatMaates Locked'), findsOneWidget);
    });
  });

  group('Phase 20 Real-World Notification Audit', () {
    test('exact SBI X0427 ₹400 example extracts ₹400.00 DEBIT to DEVANT PAL', () {
      final res = PaymentNotificationParser.parseRaw(
        packageName: 'com.google.android.apps.messaging',
        title: 'VK-SBIUPI',
        text: 'Dear UPI user A/C X0427 debited by 400.00 on date 02Dec26 trf to DEVANT PAL Refno 633622135084',
      );
      expect(res.isRejected, isFalse);
      expect(res.amountPaise, 40000);
      expect(res.direction, PaymentDirection.outgoing);
      expect(res.effectiveSourceLabel, 'SBI');
      expect(res.merchantOrPayee, 'DEVANT PAL');
      expect(res.transactionRef, '633622135084');
      expect(res.confidenceLabel, 'High');
    });

    test('rejects login alerts, balance-only, recharge & loan promos', () {
      final login = PaymentNotificationParser.parseRaw(
        packageName: 'com.google.android.apps.messaging',
        title: 'SBI Alert',
        text: 'New login alert on your SBI account at 12:30 PM',
      );
      expect(login.isRejected, isTrue);

      final balance = PaymentNotificationParser.parseRaw(
        packageName: 'com.google.android.apps.messaging',
        title: 'SBI',
        text: 'Your A/C X0427 available balance is Rs 12,500.00',
      );
      expect(balance.isRejected, isTrue);

      final recharge = PaymentNotificationParser.parseRaw(
        packageName: 'com.google.android.apps.messaging',
        title: 'Airtel',
        text: 'Recharge now for ₹299 and get ₹50 cashback',
      );
      expect(recharge.isRejected, isTrue);

      final loan = PaymentNotificationParser.parseRaw(
        packageName: 'com.google.android.apps.messaging',
        title: 'HDFC Bank',
        text: 'Loan offer up to ₹5,00,000 credited in 5 mins',
      );
      expect(loan.isRejected, isTrue);
    });
  });
}

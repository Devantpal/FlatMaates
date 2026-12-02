import 'package:drift/native.dart';
import 'package:flatmaates/data/local/database.dart'
    hide DetectedNotificationCandidate;
import 'package:flatmaates/features/expense_detection/data/detected_candidates_repository.dart';
import 'package:flatmaates/features/expense_detection/domain/android_notification_detection_platform.dart';
import 'package:flatmaates/features/expense_detection/domain/detected_notification_candidate.dart';
import 'package:flatmaates/features/expense_detection/domain/payment_notification_parser.dart';
import 'package:flutter_test/flutter_test.dart';

class _NoopPlatform implements AndroidNotificationDetectionPlatform {
  @override
  Future<List<Map<String, dynamic>>> drainPendingCandidates() async => const [];

  @override
  Future<NotificationAccessStatus> getPermissionStatus() async =>
      NotificationAccessStatus.enabled;

  @override
  Future<bool> isDetectionEnabled() async => true;

  @override
  Future<bool> openNotificationAccessSettings() async => true;

  @override
  Future<void> setDetectionEnabled(bool enabled) async {}
}

void main() {
  group('PaymentNotificationParser', () {
    test('parses ₹500 outgoing payment to Swiggy', () {
      final parsed = PaymentNotificationParser.parseRaw(
        packageName: 'com.google.android.apps.nbu.paisa.user',
        title: 'Swiggy',
        text: 'Paid ₹500 to Swiggy via UPI Ref No 412345678901',
      );

      expect(parsed.sourceAppName, 'Google Pay');
      expect(parsed.amountPaise, 50000);
      expect(parsed.formattedInputAmount, '500');
      expect(parsed.direction, PaymentDirection.outgoing);
      expect(parsed.merchantOrPayee, 'Swiggy');
      expect(parsed.transactionRef, '412345678901');
      expect(parsed.isLikelyPayment, isTrue);
    });

    test('parses ₹1,250 debited and Rs.500 formats', () {
      final commaOnly = PaymentNotificationParser.parseRaw(
        packageName: 'com.phonepe.app',
        title: 'Bank Alert',
        text: '₹1,250 debited for UPI payment',
      );
      expect(commaOnly.amountPaise, 125000);
      expect(commaOnly.direction, PaymentDirection.outgoing);

      final rsNoSpace = PaymentNotificationParser.parseRaw(
        packageName: 'net.one97.paytm',
        title: 'Paytm',
        text: 'You paid Rs.500 to Rahul',
      );
      expect(rsNoSpace.amountPaise, 50000);
      expect(rsNoSpace.direction, PaymentDirection.outgoing);
      expect(rsNoSpace.merchantOrPayee, 'Rahul');
    });

    test('parses ₹1,250.50 incoming payment from Aman Sharma', () {
      final parsed = PaymentNotificationParser.parseRaw(
        packageName: 'com.phonepe.app',
        title: 'Money Received',
        text: 'Received ₹1,250.50 from Aman Sharma',
      );

      expect(parsed.sourceAppName, 'PhonePe');
      expect(parsed.amountPaise, 125050);
      expect(parsed.formattedInputAmount, '1250.50');
      expect(parsed.direction, PaymentDirection.incoming);
      expect(parsed.merchantOrPayee, 'Aman Sharma');
      expect(parsed.isLikelyPayment, isTrue);
    });

    test('parses INR format and UTR reference', () {
      final parsed = PaymentNotificationParser.parseRaw(
        packageName: 'com.google.android.apps.messaging',
        title: 'HDFCBK',
        text: 'INR 2,500.00 debited from A/C XX1234 at Zomato UTR: 998877665544',
      );

      expect(parsed.sourceAppName, 'SMS / Messages');
      expect(parsed.amountPaise, 250000);
      expect(parsed.direction, PaymentDirection.outgoing);
      expect(parsed.merchantOrPayee, 'Zomato');
      expect(parsed.transactionRef, '998877665544');
      expect(parsed.isLikelyPayment, isTrue);
    });

    test('handles ambiguous notification without guessing amount or direction', () {
      final parsed = PaymentNotificationParser.parseRaw(
        packageName: 'in.org.npci.upiapp',
        title: 'BHIM',
        text: 'UPI transaction successful',
      );

      expect(parsed.sourceAppName, 'BHIM');
      expect(parsed.amountPaise, isNull);
      expect(parsed.direction, PaymentDirection.unknown);
      expect(parsed.isLikelyPayment, isFalse);
    });

    test('rejects OTP and phone number notifications', () {
      final otp = PaymentNotificationParser.parseRaw(
        packageName: 'com.google.android.apps.messaging',
        title: 'HDFCBK',
        text: 'Your OTP for ₹500 UPI transaction is 482910. Do not share this code.',
      );
      expect(otp.amountPaise, isNull);
      expect(otp.isLikelyPayment, isFalse);

      final phone = PaymentNotificationParser.parseRaw(
        packageName: 'com.google.android.apps.messaging',
        title: 'Missed Call',
        text: 'Missed call from +91 9876543210 at 14:30 on 01/12/2026',
      );
      expect(phone.amountPaise, isNull);
      expect(phone.isLikelyPayment, isFalse);
    });
  });

  group('DetectedCandidatesRepository deduplication & lifecycle', () {
    late AppDatabase db;
    late DetectedCandidatesRepository repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = DetectedCandidatesRepository(db, _NoopPlatform());
    });

    tearDown(() async {
      await db.close();
    });

    test('deduplicates same transactionRef and tight-window duplicates, allows distinct payments', () async {
      final t0 = DateTime.utc(2026, 12, 1, 10, 0, 0);
      final first = DetectedNotificationCandidate(
        id: 'c1',
        packageName: 'com.google.android.apps.nbu.paisa.user',
        notificationKey: 'k1',
        title: 'Swiggy',
        text: 'Paid ₹50 to Swiggy via UPI Ref No 412345678901',
        dedupHash: 'h1',
        postedAt: t0,
        receivedAt: t0,
        status: DetectedCandidateStatus.detected,
      );
      final sameRefFromSms = DetectedNotificationCandidate(
        id: 'c2',
        packageName: 'com.google.android.apps.messaging',
        notificationKey: 'k2',
        title: 'HDFCBK',
        text: 'INR 50.00 debited at Swiggy UPI Ref No 412345678901',
        dedupHash: 'h2',
        postedAt: t0.add(const Duration(seconds: 12)),
        receivedAt: t0.add(const Duration(seconds: 12)),
        status: DetectedCandidateStatus.detected,
      );
      final distinctLater = DetectedNotificationCandidate(
        id: 'c3',
        packageName: 'com.google.android.apps.nbu.paisa.user',
        notificationKey: 'k3',
        title: 'Swiggy',
        text: 'Paid ₹50 to Swiggy via UPI Ref No 999999999999',
        dedupHash: 'h3',
        postedAt: t0.add(const Duration(minutes: 5)),
        receivedAt: t0.add(const Duration(minutes: 5)),
        status: DetectedCandidateStatus.detected,
      );

      expect(await repo.insertCandidate(first), isTrue);
      expect(await repo.insertCandidate(sameRefFromSms), isFalse);
      expect(await repo.insertCandidate(distinctLater), isTrue);

      await repo.markReviewed('c1');
      await repo.markApproved('c1');
      await repo.markIgnored('c3');

      final rows = (await repo.getCandidates()).valueOrNull!;
      expect(rows.firstWhere((r) => r.id == 'c1').status,
          DetectedCandidateStatus.approved);
      expect(rows.firstWhere((r) => r.id == 'c3').status,
          DetectedCandidateStatus.ignored);
    });
  });
}

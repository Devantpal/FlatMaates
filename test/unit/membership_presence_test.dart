import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/features/members/domain/membership_models.dart';
import 'package:flatmaates/features/presence/domain/presence_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('FlatRole & MembershipStatus', () {
    test('maps valid and invalid FlatRole values', () {
      expect(FlatRole.fromDbValue('OWNER').valueOrNull, FlatRole.owner);
      expect(FlatRole.fromDbValue('admin').valueOrNull, FlatRole.admin);
      expect(FlatRole.fromDbValue('MEMBER').valueOrNull, FlatRole.member);
      expect(FlatRole.fromDbValue('SUPERADMIN').failureOrNull, isA<ValidationError>());

      expect(FlatRole.owner.canManageRoles, isTrue);
      expect(FlatRole.admin.canManageMembers, isTrue);
      expect(FlatRole.admin.canManageRoles, isFalse);
      expect(FlatRole.member.canManageMembers, isFalse);
    });

    test('maps valid and invalid MembershipStatus values', () {
      expect(
        MembershipStatus.fromDbValue('ACTIVE').valueOrNull,
        MembershipStatus.active,
      );
      expect(
        MembershipStatus.fromDbValue('LEFT').valueOrNull,
        MembershipStatus.left,
      );
      expect(
        MembershipStatus.fromDbValue('AWAY').failureOrNull,
        isA<ValidationError>(),
      );
    });
  });

  group('PresenceRange', () {
    test('rejects endDate earlier than startDate', () {
      final result = PresenceRange.create(
        status: PresenceStatus.away,
        startDate: DateTime.utc(2026, 11, 20),
        endDate: DateTime.utc(2026, 11, 18),
      );
      expect(result.isFailure, isTrue);
      expect(result.failureOrNull, isA<ValidationError>());
    });

    test('accepts valid date range and open-ended range', () {
      final singleDay = PresenceRange.create(
        status: PresenceStatus.away,
        startDate: DateTime.utc(2026, 11, 20),
        endDate: DateTime.utc(2026, 11, 20),
        reason: '  Out of town  ',
      );
      expect(singleDay.isSuccess, isTrue);
      expect(singleDay.valueOrNull?.reason, 'Out of town');

      final openEnded = PresenceRange.create(
        status: PresenceStatus.active,
        startDate: DateTime.utc(2026, 11, 21),
      );
      expect(openEnded.isSuccess, isTrue);
      expect(openEnded.valueOrNull?.endDate, isNull);
    });
  });
}

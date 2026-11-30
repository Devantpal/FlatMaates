import 'dart:io';

import 'package:flatmaates/core/errors/app_failure.dart';
import 'package:flatmaates/core/errors/supabase_error_mapper.dart';
import 'package:flatmaates/features/flat/domain/flat_models.dart';
import 'package:flatmaates/features/members/domain/membership_models.dart';
import 'package:flatmaates/features/presence/domain/presence_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

void main() {
  group('FlatValidators & Statuses', () {
    test('validateFlatName enforces length bounds', () {
      expect(FlatValidators.validateFlatName(''), isNotNull);
      expect(FlatValidators.validateFlatName('A'), isNotNull);
      expect(FlatValidators.validateFlatName('Flat 4B'), isNull);
    });

    test('validateInviteCode and validateInviteParams enforce bounds', () {
      expect(FlatValidators.validateInviteCode('123'), isNotNull);
      expect(FlatValidators.validateInviteCode('ABCDEF123456'), isNull);
      expect(
        FlatValidators.validateInviteParams(expiresInHours: 0, maxUses: 5).isFailure,
        isTrue,
      );
      expect(
        FlatValidators.validateInviteParams(expiresInHours: 72, maxUses: 101).isFailure,
        isTrue,
      );
      expect(
        FlatValidators.validateInviteParams(expiresInHours: 72, maxUses: 10).isSuccess,
        isTrue,
      );
    });

    test('FlatStatus and InviteStatus parse valid and invalid DB values', () {
      expect(FlatStatus.fromDbValue('ACTIVE').valueOrNull, FlatStatus.active);
      expect(FlatStatus.fromDbValue('ARCHIVED').valueOrNull, FlatStatus.archived);
      expect(FlatStatus.fromDbValue('UNKNOWN').isFailure, isTrue);

      expect(InviteStatus.fromDbValue('EXHAUSTED').valueOrNull, InviteStatus.exhausted);
      expect(InviteStatus.fromDbValue('REVOKED').valueOrNull, InviteStatus.revoked);
      expect(InviteStatus.fromDbValue('NOPE').isFailure, isTrue);
    });
  });

  group('Role & Membership Lifecycle', () {
    test('FlatRole permission helpers match hierarchy', () {
      expect(FlatRole.owner.canManageMembers, isTrue);
      expect(FlatRole.owner.canManageRoles, isTrue);
      expect(FlatRole.admin.canManageMembers, isTrue);
      expect(FlatRole.admin.canManageRoles, isFalse);
      expect(FlatRole.member.canManageMembers, isFalse);
      expect(FlatRole.member.canManageRoles, isFalse);
    });

    test('MembershipStatus tracks ACTIVE vs LEFT', () {
      expect(MembershipStatus.active.isActive, isTrue);
      expect(MembershipStatus.left.isActive, isFalse);
    });
  });

  group('PresenceRange', () {
    test('rejects endDate earlier than startDate and accepts valid ranges', () {
      final invalid = PresenceRange.create(
        status: PresenceStatus.away,
        startDate: DateTime(2026, 12, 10),
        endDate: DateTime(2026, 12, 5),
      );
      expect(invalid.isFailure, isTrue);

      final valid = PresenceRange.create(
        status: PresenceStatus.away,
        startDate: DateTime(2026, 12, 5),
        endDate: DateTime(2026, 12, 10),
        reason: 'Trip',
      );
      expect(valid.isSuccess, isTrue);
    });
  });

  group('SupabaseErrorMapper', () {
    test('maps SocketException and PostgrestException codes to typed AppFailures', () {
      final net = SupabaseErrorMapper.map(
        const SocketException('No route to host'),
        StackTrace.current,
        context: 'test',
      );
      expect(net, isA<NetworkError>());

      final authz = SupabaseErrorMapper.map(
        const sb.PostgrestException(message: 'Only flat OWNER can change roles', code: '42501'),
        StackTrace.current,
        context: 'test',
      );
      expect(authz, isA<AuthorizationError>());

      final conflict = SupabaseErrorMapper.map(
        const sb.PostgrestException(message: 'You are already an active member of this flat', code: '23505'),
        StackTrace.current,
        context: 'test',
      );
      expect(conflict, isA<ConflictError>());

      final rule = SupabaseErrorMapper.map(
        const sb.PostgrestException(message: 'Invalid or expired invite code', code: 'P0001'),
        StackTrace.current,
        context: 'test',
      );
      expect(rule, isA<BusinessRuleError>());
    });
  });
}

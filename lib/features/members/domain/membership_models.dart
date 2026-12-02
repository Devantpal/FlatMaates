import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';

/// Role of a user within a flat.
enum FlatRole {
  owner('OWNER'),
  admin('ADMIN'),
  member('MEMBER');

  const FlatRole(this.dbValue);

  final String dbValue;

  bool get isOwner => this == owner;
  bool get isAdmin => this == admin;
  bool get isMember => this == member;
  bool get canManageMembers => this == owner || this == admin;
  bool get canManageRoles => this == owner;

  static Result<FlatRole> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final role in FlatRole.values) {
      if (role.dbValue == normalized) {
        return Success<FlatRole>(role);
      }
    }
    return Failure<FlatRole>(
      ValidationError(
        userMessage: 'Invalid flat role.',
        developerMessage: 'Unrecognized FlatRole: $raw',
      ),
    );
  }
}

/// Membership lifecycle status (whether the user belongs to the flat).
///
/// Temporary absence is modeled separately in `PresenceStatus`, not here.
enum MembershipStatus {
  active('ACTIVE'),
  left('LEFT');

  const MembershipStatus(this.dbValue);

  final String dbValue;

  bool get isActive => this == active;

  static Result<MembershipStatus> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final status in MembershipStatus.values) {
      if (status.dbValue == normalized) {
        return Success<MembershipStatus>(status);
      }
    }
    return Failure<MembershipStatus>(
      ValidationError(
        userMessage: 'Invalid membership status.',
        developerMessage: 'Unrecognized MembershipStatus: $raw',
      ),
    );
  }
}

/// Safe member entity combining membership state with restricted co-member profile fields.
///
/// Never includes co-member `email` or `phone`.
final class FlatMember {
  const FlatMember({
    required this.id,
    required this.flatId,
    required this.userId,
    required this.role,
    required this.status,
    required this.joinedAt,
    this.leftAt,
    required this.fullName,
    this.avatarUrl,
    this.upiId,
  });

  final String id;
  final String flatId;
  final String userId;
  final FlatRole role;
  final MembershipStatus status;
  final DateTime joinedAt;
  final DateTime? leftAt;
  final String fullName;
  final String? avatarUrl;
  final String? upiId;
}

import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../../members/domain/membership_models.dart';

enum FlatStatus {
  active('ACTIVE'),
  archived('ARCHIVED');

  const FlatStatus(this.dbValue);
  final String dbValue;

  static Result<FlatStatus> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final s in FlatStatus.values) {
      if (s.dbValue == normalized) return Success<FlatStatus>(s);
    }
    return Failure<FlatStatus>(
      ValidationError(
        userMessage: 'Invalid flat status.',
        developerMessage: 'Unrecognized FlatStatus: $raw',
      ),
    );
  }
}

enum InviteStatus {
  active('ACTIVE'),
  expired('EXPIRED'),
  revoked('REVOKED'),
  exhausted('EXHAUSTED');

  const InviteStatus(this.dbValue);
  final String dbValue;

  static Result<InviteStatus> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final s in InviteStatus.values) {
      if (s.dbValue == normalized) return Success<InviteStatus>(s);
    }
    return Failure<InviteStatus>(
      ValidationError(
        userMessage: 'Invalid invite status.',
        developerMessage: 'Unrecognized InviteStatus: $raw',
      ),
    );
  }
}

final class Flat {
  const Flat({
    required this.id,
    required this.name,
    this.description,
    required this.createdBy,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String name;
  final String? description;
  final String createdBy;
  final FlatStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;
}

final class FlatInvite {
  const FlatInvite({
    required this.id,
    required this.flatId,
    required this.createdBy,
    required this.expiresAt,
    required this.maxUses,
    required this.usedCount,
    required this.status,
    required this.createdAt,
  });

  final String id;
  final String flatId;
  final String createdBy;
  final DateTime expiresAt;
  final int maxUses;
  final int usedCount;
  final InviteStatus status;
  final DateTime createdAt;
}

final class CreatedInviteResult {
  const CreatedInviteResult({
    required this.inviteId,
    required this.rawCode,
    required this.expiresAt,
    required this.maxUses,
  });

  final String inviteId;
  final String rawCode;
  final DateTime expiresAt;
  final int maxUses;
}

final class JoinFlatResult {
  const JoinFlatResult({
    required this.flatId,
    required this.flatName,
    required this.memberId,
    required this.role,
  });

  final String flatId;
  final String flatName;
  final String memberId;
  final FlatRole role;
}

final class FlatValidators {
  const FlatValidators._();

  static String? validateFlatName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Flat name is required.';
    }
    if (trimmed.length < 2) {
      return 'Flat name must be at least 2 characters.';
    }
    if (trimmed.length > 80) {
      return 'Flat name must be 80 characters or less.';
    }
    return null;
  }

  static String? validateInviteCode(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Invite code is required.';
    }
    if (trimmed.length < 6) {
      return 'Enter a valid invite code.';
    }
    return null;
  }

  static Result<void> validateInviteParams({
    required int expiresInHours,
    required int maxUses,
  }) {
    if (expiresInHours < 1 || expiresInHours > 720) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Expiry must be between 1 and 720 hours.',
          developerMessage: 'Invalid expiresInHours',
        ),
      );
    }
    if (maxUses < 1 || maxUses > 100) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Max uses must be between 1 and 100.',
          developerMessage: 'Invalid maxUses',
        ),
      );
    }
    return const Success<void>(null);
  }
}

import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';

enum NotificationAccessStatus {
  notAvailable,
  disabled,
  enabled,
}

enum DetectedCandidateStatus {
  detected('DETECTED'),
  reviewed('REVIEWED'),
  approved('APPROVED'),
  ignored('IGNORED');

  const DetectedCandidateStatus(this.dbValue);
  final String dbValue;

  bool get isDetected => this == detected;
  bool get isReviewed => this == reviewed;
  bool get isApproved => this == approved;
  bool get isIgnored => this == ignored;

  static Result<DetectedCandidateStatus> fromDbValue(String raw) {
    final normalized = raw.trim().toUpperCase();
    for (final s in DetectedCandidateStatus.values) {
      if (s.dbValue == normalized) return Success<DetectedCandidateStatus>(s);
    }
    return Failure<DetectedCandidateStatus>(
      ValidationError(
        userMessage: 'Invalid candidate status.',
        developerMessage: 'Unrecognized DetectedCandidateStatus: $raw',
      ),
    );
  }
}

/// Configurable local package allowlist abstraction.
///
/// In Phase 9.1, this filters obviously irrelevant packages when configured
/// without performing payment parsing or claiming provider classification.
final class DetectionPackageAllowlist {
  const DetectionPackageAllowlist({
    this.allowedPackages = const <String>{},
  });

  final Set<String> allowedPackages;

  bool isAllowed(String packageName) {
    final trimmed = packageName.trim();
    if (trimmed.isEmpty) return false;
    if (allowedPackages.isEmpty) return true;
    return allowedPackages.contains(trimmed);
  }
}

/// Local-only detected Android notification candidate.
///
/// Untrusted event source: NOT an expense, NOT a payment, NOT ledger data.
/// Never uploaded to Supabase or attached automatically to a flat.
final class DetectedNotificationCandidate {
  const DetectedNotificationCandidate({
    required this.id,
    required this.packageName,
    required this.notificationKey,
    required this.title,
    required this.text,
    required this.dedupHash,
    required this.postedAt,
    required this.receivedAt,
    required this.status,
  });

  static const int maxPackageLength = 160;
  static const int maxKeyLength = 256;
  static const int maxTitleLength = 240;
  static const int maxTextLength = 600;

  final String id;
  final String packageName;
  final String notificationKey;
  final String title;
  final String text;
  final String dedupHash;
  final DateTime postedAt;
  final DateTime receivedAt;
  final DetectedCandidateStatus status;

  /// Deterministic 64-bit FNV-1a hex digest computed BEFORE truncation.
  static String computeDedupHash({
    required String packageName,
    required String notificationKey,
    required int postedAtMs,
  }) {
    final input = '$packageName|$notificationKey|$postedAtMs';
    var hash = 0xcbf29ce484222325;
    const prime = 0x100000001b3;
    for (final codeUnit in input.codeUnits) {
      hash ^= codeUnit;
      hash = (hash * prime) & 0xFFFFFFFFFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(16, '0');
  }

  static String sanitizeText(String? raw, int maxLength) {
    if (raw == null) return '';
    final cleaned = raw
        .replaceAll(RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F]'), ' ')
        .trim();
    if (cleaned.length <= maxLength) return cleaned;
    return cleaned.substring(0, maxLength);
  }

  static Result<DetectedNotificationCandidate> fromPlatformMap(
    Map<String, dynamic> map,
  ) {
    final rawPkg = map['packageName'];
    if (rawPkg is! String || rawPkg.trim().isEmpty) {
      return const Failure<DetectedNotificationCandidate>(
        ValidationError(
          userMessage: 'Invalid notification package.',
          developerMessage: 'Missing packageName in platform event',
        ),
      );
    }

    final packageName = sanitizeText(rawPkg, maxPackageLength);
    final notificationKey = sanitizeText(
      (map['notificationKey'] as String?) ?? '',
      maxKeyLength,
    );
    final rawPosted = map['postedAtMs'];
    final rawReceived = map['receivedAtMs'];
    if (rawPosted is! int || rawReceived is! int) {
      return const Failure<DetectedNotificationCandidate>(
        ValidationError(
          userMessage: 'Invalid notification timestamp.',
          developerMessage: 'Missing postedAtMs or receivedAtMs',
        ),
      );
    }

    final rawDedup = map['dedupHash'];
    final dedupHash = (rawDedup is String && rawDedup.trim().isNotEmpty)
        ? rawDedup.trim()
        : computeDedupHash(
            packageName: packageName,
            notificationKey: notificationKey,
            postedAtMs: rawPosted,
          );

    final title = sanitizeText(map['title'] as String?, maxTitleLength);
    final text = sanitizeText(map['text'] as String?, maxTextLength);
    final id = (map['id'] as String?)?.trim();

    return Success<DetectedNotificationCandidate>(
      DetectedNotificationCandidate(
        id: (id == null || id.isEmpty) ? dedupHash : id,
        packageName: packageName,
        notificationKey: notificationKey,
        title: title,
        text: text,
        dedupHash: dedupHash,
        postedAt: DateTime.fromMillisecondsSinceEpoch(rawPosted, isUtc: true),
        receivedAt:
            DateTime.fromMillisecondsSinceEpoch(rawReceived, isUtc: true),
        status: DetectedCandidateStatus.detected,
      ),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DetectedNotificationCandidate &&
          other.id == id &&
          other.dedupHash == dedupHash &&
          other.status == status);

  @override
  int get hashCode => Object.hash(id, dedupHash, status);
}

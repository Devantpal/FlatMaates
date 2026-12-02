import 'package:drift/drift.dart' as drift;

import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../../../data/local/database.dart'
    hide DetectedNotificationCandidate;
import '../domain/android_notification_detection_platform.dart';
import '../domain/detected_notification_candidate.dart';
import '../domain/payment_notification_parser.dart';

/// Local-only repository for detected Android notification candidates.
///
/// Strictly on-device: never uploads raw notification content to Supabase,
/// never creates expenses/ledger entries, and never auto-assigns a flat.
final class DetectedCandidatesRepository {
  const DetectedCandidatesRepository(
    this._db,
    this._platform, {
    this.allowlist = const DetectionPackageAllowlist(),
  });

  final AppDatabase _db;
  final AndroidNotificationDetectionPlatform _platform;
  final DetectionPackageAllowlist allowlist;

  Future<Result<int>> syncFromPlatform() async {
    try {
      final rawEvents = await _platform.drainPendingCandidates();
      var inserted = 0;
      for (final raw in rawEvents) {
        final parsed = DetectedNotificationCandidate.fromPlatformMap(raw);
        if (parsed.isFailure) continue;
        final candidate = parsed.valueOrNull!;
        if (!allowlist.isAllowed(candidate.packageName)) continue;
        final didInsert = await insertCandidate(candidate);
        if (didInsert) inserted++;
      }
      return Success<int>(inserted);
    } catch (e, st) {
      return Failure<int>(
        DatabaseError(
          userMessage: 'Unable to sync local notification candidates.',
          developerMessage: e.toString(),
          cause: e,
          stackTrace: st,
        ),
      );
    }
  }

  /// Inserts a candidate into local Drift storage with deterministic
  /// deduplication on [DetectedNotificationCandidate.dedupHash].
  /// Returns `true` if inserted, `false` if duplicate or filtered.
  Future<bool> insertCandidate(DetectedNotificationCandidate candidate) async {
    if (!allowlist.isAllowed(candidate.packageName)) return false;
    return _db.transaction(() async {
      final existing = await (_db.select(_db.detectedNotificationCandidates)
            ..where((t) => t.dedupHash.equals(candidate.dedupHash))
            ..limit(1))
          .getSingleOrNull();
      if (existing != null) return false;

      // Semantic deduplication for duplicate notifications of the same payment
      // (e.g. same transaction reference or same source+amount+direction within 90s).
      final incomingParsed = PaymentNotificationParser.parse(candidate);
      final windowStart =
          candidate.postedAt.subtract(const Duration(seconds: 90));
      final windowEnd = candidate.postedAt.add(const Duration(seconds: 90));
      final nearby = await (_db.select(_db.detectedNotificationCandidates)
            ..where((t) =>
                t.postedAt.isBetweenValues(windowStart, windowEnd))
            ..limit(25))
          .get();

      for (final row in nearby) {
        final existingParsed = PaymentNotificationParser.parseRaw(
          packageName: row.packageName,
          title: row.title,
          text: row.body,
        );
        if (incomingParsed.transactionRef != null &&
            existingParsed.transactionRef != null &&
            incomingParsed.transactionRef == existingParsed.transactionRef) {
          return false;
        }
        if (row.packageName == candidate.packageName &&
            incomingParsed.amountPaise != null &&
            existingParsed.amountPaise == incomingParsed.amountPaise &&
            incomingParsed.direction == existingParsed.direction) {
          return false;
        }
      }

      await _db.into(_db.detectedNotificationCandidates).insert(
            DetectedNotificationCandidatesCompanion.insert(
              id: candidate.id,
              packageName: candidate.packageName,
              notificationKey: candidate.notificationKey,
              title: candidate.title,
              body: candidate.text,
              dedupHash: candidate.dedupHash,
              postedAt: candidate.postedAt,
              receivedAt: candidate.receivedAt,
              status: candidate.status.dbValue,
            ),
            mode: drift.InsertMode.insertOrIgnore,
          );
      return true;
    });
  }

  Future<Result<List<DetectedNotificationCandidate>>> getCandidates({
    int limit = 100,
  }) async {
    try {
      final rows = await (_db.select(_db.detectedNotificationCandidates)
            ..orderBy([
              (t) => drift.OrderingTerm.desc(t.receivedAt),
              (t) => drift.OrderingTerm.desc(t.id),
            ])
            ..limit(limit))
          .get();

      final list = <DetectedNotificationCandidate>[];
      for (final r in rows) {
        final st = DetectedCandidateStatus.fromDbValue(r.status);
        if (st.isFailure) continue;
        list.add(
          DetectedNotificationCandidate(
            id: r.id,
            packageName: r.packageName,
            notificationKey: r.notificationKey,
            title: r.title,
            text: r.body,
            dedupHash: r.dedupHash,
            postedAt: r.postedAt,
            receivedAt: r.receivedAt,
            status: st.valueOrNull!,
          ),
        );
      }
      return Success<List<DetectedNotificationCandidate>>(list);
    } catch (e, st) {
      return Failure<List<DetectedNotificationCandidate>>(
        DatabaseError(
          userMessage: 'Unable to load detected notification candidates.',
          developerMessage: e.toString(),
          cause: e,
          stackTrace: st,
        ),
      );
    }
  }

  Future<Result<void>> markIgnored(String candidateId) =>
      _updateStatus(candidateId, DetectedCandidateStatus.ignored);

  Future<Result<void>> markReviewed(String candidateId) =>
      _updateStatus(candidateId, DetectedCandidateStatus.reviewed);

  Future<Result<void>> markApproved(String candidateId) =>
      _updateStatus(candidateId, DetectedCandidateStatus.approved);

  Future<Result<void>> _updateStatus(
    String candidateId,
    DetectedCandidateStatus status,
  ) async {
    try {
      await (_db.update(_db.detectedNotificationCandidates)
            ..where((t) => t.id.equals(candidateId)))
          .write(
        DetectedNotificationCandidatesCompanion(
          status: drift.Value(status.dbValue),
        ),
      );
      return const Success<void>(null);
    } catch (e, st) {
      return Failure<void>(
        DatabaseError(
          userMessage: 'Unable to update candidate status.',
          developerMessage: e.toString(),
          cause: e,
          stackTrace: st,
        ),
      );
    }
  }
}

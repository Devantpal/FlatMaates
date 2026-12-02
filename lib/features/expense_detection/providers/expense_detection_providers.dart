import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/bootstrap/providers.dart';
import '../../../core/errors/app_failure.dart';
import '../data/detected_candidates_repository.dart';
import '../data/method_channel_notification_detection_platform.dart';
import '../domain/android_notification_detection_platform.dart';
import '../domain/detected_notification_candidate.dart';

final Provider<AndroidNotificationDetectionPlatform>
    androidNotificationDetectionPlatformProvider =
    Provider<AndroidNotificationDetectionPlatform>((ref) {
  final platform = MethodChannelNotificationDetectionPlatform();
  platform.setOnCandidateDetected(() {
    ref.invalidate(detectedCandidatesProvider);
  });
  ref.onDispose(() => platform.setOnCandidateDetected(null));
  return platform;
});

final detectedCandidatesRepositoryProvider =
    Provider<DetectedCandidatesRepository>((ref) {
  final db = ref.watch(appDatabaseProvider);
  final platform = ref.watch(androidNotificationDetectionPlatformProvider);
  return DetectedCandidatesRepository(db, platform);
});

final notificationAccessStatusProvider =
    FutureProvider<NotificationAccessStatus>((ref) {
  return ref
      .watch(androidNotificationDetectionPlatformProvider)
      .getPermissionStatus();
});

final detectionEnabledProvider = FutureProvider<bool>((ref) {
  return ref
      .watch(androidNotificationDetectionPlatformProvider)
      .isDetectionEnabled();
});

final detectedCandidatesProvider =
    FutureProvider<List<DetectedNotificationCandidate>>((ref) async {
  final repo = ref.watch(detectedCandidatesRepositoryProvider);
  await repo.syncFromPlatform();
  final res = await repo.getCandidates();
  return res.fold(
    onSuccess: (items) => items,
    onFailure: (failure) => throw failure,
  );
});

class ExpenseDetectionActionState {
  const ExpenseDetectionActionState({
    this.isSubmitting = false,
    this.failure,
  });

  final bool isSubmitting;
  final AppFailure? failure;
}

final expenseDetectionControllerProvider =
    NotifierProvider<ExpenseDetectionController, ExpenseDetectionActionState>(
  ExpenseDetectionController.new,
);

class ExpenseDetectionController extends Notifier<ExpenseDetectionActionState> {
  @override
  ExpenseDetectionActionState build() => const ExpenseDetectionActionState();

  Future<void> openSystemSettings() async {
    await ref
        .read(androidNotificationDetectionPlatformProvider)
        .openNotificationAccessSettings();
  }

  Future<void> setDetectionEnabled(bool enabled) async {
    if (state.isSubmitting) return;
    state = const ExpenseDetectionActionState(isSubmitting: true);
    await ref
        .read(androidNotificationDetectionPlatformProvider)
        .setDetectionEnabled(enabled);
    state = const ExpenseDetectionActionState();
    ref.invalidate(detectionEnabledProvider);
  }

  Future<void> markIgnored(String candidateId) async {
    if (state.isSubmitting) return;
    state = const ExpenseDetectionActionState(isSubmitting: true);
    final res = await ref
        .read(detectedCandidatesRepositoryProvider)
        .markIgnored(candidateId);
    res.fold(
      onSuccess: (_) {
        state = const ExpenseDetectionActionState();
        ref.invalidate(detectedCandidatesProvider);
      },
      onFailure: (failure) {
        state = ExpenseDetectionActionState(failure: failure);
      },
    );
  }

  Future<void> markReviewed(String candidateId) async {
    if (state.isSubmitting) return;
    state = const ExpenseDetectionActionState(isSubmitting: true);
    final res = await ref
        .read(detectedCandidatesRepositoryProvider)
        .markReviewed(candidateId);
    res.fold(
      onSuccess: (_) {
        state = const ExpenseDetectionActionState();
        ref.invalidate(detectedCandidatesProvider);
      },
      onFailure: (failure) {
        state = ExpenseDetectionActionState(failure: failure);
      },
    );
  }

  Future<void> markApproved(String candidateId) async {
    final res = await ref
        .read(detectedCandidatesRepositoryProvider)
        .markApproved(candidateId);
    res.fold(
      onSuccess: (_) {
        state = const ExpenseDetectionActionState();
        ref.invalidate(detectedCandidatesProvider);
      },
      onFailure: (failure) {
        state = ExpenseDetectionActionState(failure: failure);
      },
    );
  }
}

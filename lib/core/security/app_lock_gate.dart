import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/presentation/auth_providers.dart';
import '../widgets/flatmaates_logo.dart';
import 'app_lock_service.dart';

final class AppLockState {
  const AppLockState({
    this.isEnabled = false,
    this.isLocked = false,
    this.isSupported = false,
    this.isAuthenticating = false,
    this.hasAttemptedAutoUnlock = false,
    this.errorMessage,
  });

  final bool isEnabled;
  final bool isLocked;
  final bool isSupported;
  final bool isAuthenticating;
  final bool hasAttemptedAutoUnlock;
  final String? errorMessage;

  AppLockState copyWith({
    bool? isEnabled,
    bool? isLocked,
    bool? isSupported,
    bool? isAuthenticating,
    bool? hasAttemptedAutoUnlock,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AppLockState(
      isEnabled: isEnabled ?? this.isEnabled,
      isLocked: isLocked ?? this.isLocked,
      isSupported: isSupported ?? this.isSupported,
      isAuthenticating: isAuthenticating ?? this.isAuthenticating,
      hasAttemptedAutoUnlock:
          hasAttemptedAutoUnlock ?? this.hasAttemptedAutoUnlock,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class AppLockController extends Notifier<AppLockState> {
  String? _loadedUserId;

  @override
  AppLockState build() {
    final user = ref.watch(authStateStreamProvider).value;
    if (user == null) {
      _loadedUserId = null;
      return const AppLockState();
    }
    if (_loadedUserId != user.id) {
      _loadedUserId = user.id;
      Future.microtask(() => _loadForUser(user.id));
    }
    return const AppLockState();
  }

  Future<void> _loadForUser(String userId) async {
    final svc = ref.read(biometricLockServiceProvider);
    final supported = await svc.isDeviceSupported();
    final enabled = await svc.isAppLockEnabled(userId);
    if (_loadedUserId != userId) return;
    state = state.copyWith(
      isSupported: supported,
      isEnabled: enabled,
      isLocked: enabled,
      hasAttemptedAutoUnlock: false,
      clearError: true,
    );
    if (enabled && supported) {
      _maybeAutoUnlock();
    }
  }

  void _maybeAutoUnlock() {
    if (!state.isEnabled || !state.isLocked) return;
    if (state.isAuthenticating || state.hasAttemptedAutoUnlock) return;
    // Do not race with active email/OAuth sign-in or deep-link processing.
    if (ref.read(authControllerProvider).isLoading) return;
    state = state.copyWith(hasAttemptedAutoUnlock: true);
    Future.microtask(() => unlock());
  }

  Future<bool> setEnabled(bool enabled) async {
    final user = ref.read(authStateStreamProvider).value;
    if (user == null) return false;
    final svc = ref.read(biometricLockServiceProvider);
    if (enabled) {
      final supported = await svc.isDeviceSupported();
      if (!supported) {
        state = state.copyWith(
          isSupported: false,
          errorMessage:
              'Biometric or device lock is not available on this device.',
        );
        return false;
      }
      final ok = await svc.authenticate(
        reason: 'Confirm your identity to enable FlatMaates App Lock',
      );
      if (!ok) {
        state = state.copyWith(
          errorMessage: 'Authentication cancelled. App Lock was not enabled.',
        );
        return false;
      }
    }
    await svc.setAppLockEnabled(user.id, enabled);
    state = state.copyWith(
      isEnabled: enabled,
      isLocked: false,
      hasAttemptedAutoUnlock: false,
      clearError: true,
    );
    return true;
  }

  void lockIfEnabled({bool autoPrompt = true}) {
    if (state.isEnabled && !state.isLocked) {
      state = state.copyWith(
        isLocked: true,
        hasAttemptedAutoUnlock: false,
        clearError: true,
      );
      if (autoPrompt && state.isSupported) {
        _maybeAutoUnlock();
      }
    }
  }

  Future<void> unlock() async {
    if (state.isAuthenticating) return;
    state = state.copyWith(
      isAuthenticating: true,
      hasAttemptedAutoUnlock: true,
      clearError: true,
    );
    final ok = await ref.read(biometricLockServiceProvider).authenticate(
          reason: 'Unlock FlatMaates',
        );
    state = state.copyWith(
      isAuthenticating: false,
      isLocked: !ok,
      errorMessage:
          ok ? null : 'Authentication failed or cancelled. Try again.',
    );
  }
}

final appLockControllerProvider =
    NotifierProvider<AppLockController, AppLockState>(AppLockController.new);

/// Wraps authenticated app routes with biometric/device-credential lock when enabled.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  bool _wasBackgrounded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // BiometricPrompt briefly pauses/resumes MainActivity while authenticating.
    if (ref.read(appLockControllerProvider).isAuthenticating) {
      return;
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _wasBackgrounded = true;
    } else if (state == AppLifecycleState.resumed && _wasBackgrounded) {
      _wasBackgrounded = false;
      ref.read(appLockControllerProvider.notifier).lockIfEnabled();
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateStreamProvider).value;
    final lockState = ref.watch(appLockControllerProvider);
    final authLoading = ref.watch(authControllerProvider).isLoading;

    if (user == null || !lockState.isEnabled || !lockState.isLocked) {
      return widget.child;
    }

    // If OAuth/deep-link finished while locked, trigger auto-prompt once.
    if (!authLoading &&
        lockState.isSupported &&
        !lockState.hasAttemptedAutoUnlock &&
        !lockState.isAuthenticating) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(appLockControllerProvider.notifier)._maybeAutoUnlock();
        }
      });
    }

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: Material(
            color: Theme.of(context).colorScheme.surface,
            child: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const FlatMaatesLogo(size: 80),
                      const SizedBox(height: 16),
                      Text(
                        'FlatMaates Locked',
                        style: Theme.of(context)
                            .textTheme
                            .headlineSmall
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        lockState.isAuthenticating
                            ? 'Verifying your identity...'
                            : 'Unlock with your fingerprint, face, or device PIN.',
                        textAlign: TextAlign.center,
                      ),
                      if (lockState.errorMessage != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          lockState.errorMessage!,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 24),
                      if (lockState.hasAttemptedAutoUnlock &&
                          !lockState.isAuthenticating)
                        FilledButton.icon(
                          onPressed: () => ref
                              .read(appLockControllerProvider.notifier)
                              .unlock(),
                          icon: const Icon(Icons.fingerprint),
                          label: const Text('Unlock'),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

import '../../app/bootstrap/providers.dart';
import '../security/secure_storage_service.dart';

/// Device-local biometric / device-credential unlock service.
///
/// Biometric data is NEVER sent to Supabase or stored in app storage.
abstract interface class BiometricLockService {
  Future<bool> isDeviceSupported();
  Future<bool> authenticate({required String reason});
  Future<bool> isAppLockEnabled(String userId);
  Future<void> setAppLockEnabled(String userId, bool enabled);
}

final class LocalAuthBiometricLockService implements BiometricLockService {
  LocalAuthBiometricLockService(this._auth, this._storage);

  final LocalAuthentication _auth;
  final SecureStorageService _storage;

  static String _prefKey(String userId) => 'app_lock_enabled_$userId';

  @override
  Future<bool> isDeviceSupported() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      return supported || canCheck;
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate({required String reason}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } on PlatformException {
      return false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> isAppLockEnabled(String userId) async {
    try {
      return (await _storage.read(key: _prefKey(userId))) == 'true';
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> setAppLockEnabled(String userId, bool enabled) async {
    try {
      if (enabled) {
        await _storage.write(key: _prefKey(userId), value: 'true');
      } else {
        await _storage.delete(key: _prefKey(userId));
      }
    } catch (_) {}
  }
}

final biometricLockServiceProvider = Provider<BiometricLockService>((ref) {
  return LocalAuthBiometricLockService(
    LocalAuthentication(),
    ref.watch(secureStorageProvider),
  );
});

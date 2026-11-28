import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import 'diagnostic_log.dart';

const _secureStorage = FlutterSecureStorage();
const _prefKey = 'biometric_lock_enabled';

/// The optional lock: when on, the saved login only opens after Face ID,
/// fingerprint or the device PIN.
class BiometricLock {
  final _auth = LocalAuthentication();

  Future<bool> isDeviceSupported() async {
    try {
      return await _auth.canCheckBiometrics && await _auth.isDeviceSupported();
    } on Exception catch (error, stackTrace) {
      DiagnosticLog.instance.error('biometric_lock', error, stackTrace);
      return false;
    }
  }

  Future<bool> isEnabled() async =>
      await _secureStorage.read(key: _prefKey) == '1';

  Future<void> setEnabled(bool isEnabled) => isEnabled
      ? _secureStorage.write(key: _prefKey, value: '1')
      : _secureStorage.delete(key: _prefKey);

  /// False on anything - cancelled, not enrolled, locked out ...
  Future<bool> authenticate({required String reason}) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        persistAcrossBackgrounding: true,
      );
    } on Exception catch (error, stackTrace) {
      DiagnosticLog.instance.error('biometric_lock', error, stackTrace);
      return false;
    }
  }
}

final biometricLockProvider = Provider((ref) => BiometricLock());

/// Whether the app waits for the biometric unlock - set at launch.
class IsLockedNotifier extends Notifier<bool> {
  IsLockedNotifier({required this.initial});

  final bool initial;

  @override
  bool build() => initial;

  void unlock() => state = false;
}

final isLockedProvider = NotifierProvider<IsLockedNotifier, bool>(
  () => IsLockedNotifier(initial: false),
);

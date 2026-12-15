
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

class AppLockService extends ChangeNotifier {
  AppLockService._();

  static final AppLockService instance = AppLockService._();

  static const String _enabledKey = 'abx_app_lock_enabled';
  static const String _pinKey = 'abx_app_lock_pin';
  static const String _biometricKey = 'abx_app_lock_biometrics';

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  final LocalAuthentication _localAuth = LocalAuthentication();

  bool _enabled = false;
  bool _biometricEnabled = false;

  bool get isEnabled => _enabled;
  bool get biometricEnabled => _biometricEnabled;

  Future<void> load() async {
    try {
      _enabled = await _storage.read(key: _enabledKey) == 'true';
      _biometricEnabled =
          await _storage.read(key: _biometricKey) == 'true';
    } catch (error) {
      debugPrint('AppLockService.load failed: $error');
      _enabled = false;
      _biometricEnabled = false;
    }

    notifyListeners();
  }

  Future<bool> hasPin() async {
    try {
      final savedPin = await _storage.read(key: _pinKey);
      return savedPin != null && savedPin.isNotEmpty;
    } catch (error) {
      debugPrint('AppLockService.hasPin failed: $error');
      return false;
    }
  }

  Future<void> enableWithPin(String pin) async {
    if (!RegExp(r'^\d{4,8}$').hasMatch(pin)) {
      throw ArgumentError('Use a PIN containing 4 to 8 digits.');
    }

    await _storage.write(key: _pinKey, value: pin);
    await _storage.write(key: _enabledKey, value: 'true');

    _enabled = true;
    notifyListeners();
  }

  Future<bool> verifyPin(String pin) async {
    try {
      final savedPin = await _storage.read(key: _pinKey);
      return savedPin != null && savedPin == pin;
    } catch (error) {
      debugPrint('AppLockService.verifyPin failed: $error');
      return false;
    }
  }

  Future<void> changePin(
    String currentPin,
    String newPin,
  ) async {
    if (!await verifyPin(currentPin)) {
      throw StateError('The current app-lock PIN is incorrect.');
    }

    if (!RegExp(r'^\d{4,8}$').hasMatch(newPin)) {
      throw ArgumentError('Use a PIN containing 4 to 8 digits.');
    }

    await _storage.write(key: _pinKey, value: newPin);
    notifyListeners();
  }

  Future<void> disableWithPin(String pin) async {
    if (!await verifyPin(pin)) {
      throw StateError('The current app-lock PIN is incorrect.');
    }

    await _storage.delete(key: _pinKey);
    await _storage.delete(key: _biometricKey);
    await _storage.write(key: _enabledKey, value: 'false');

    _enabled = false;
    _biometricEnabled = false;

    notifyListeners();
  }

  Future<bool> canUseBiometrics() async {
    try {
      final canCheck = await _localAuth.canCheckBiometrics;

      if (!canCheck) {
        return false;
      }

      final availableBiometrics =
          await _localAuth.getAvailableBiometrics();

      return availableBiometrics.isNotEmpty;
    } catch (error) {
      debugPrint(
        'AppLockService.canUseBiometrics failed: $error',
      );
      return false;
    }
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    if (enabled && !_enabled) {
      throw StateError('Enable app lock with a PIN first.');
    }

    if (enabled && !await canUseBiometrics()) {
      throw StateError(
        'Biometric authentication is not available on this device.',
      );
    }

    await _storage.write(
      key: _biometricKey,
      value: enabled ? 'true' : 'false',
    );

    _biometricEnabled = enabled;
    notifyListeners();
  }

  /// Uses Android system authentication.
  ///
  /// biometricOnly: false allows the operating system to offer
  /// device credentials, such as PIN, pattern, or password,
  /// when supported by the device.
  Future<bool> authenticateBiometric() async {
    if (!_biometricEnabled) {
      return false;
    }

    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Unlock your abX vault',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );

      return authenticated;
    } catch (error) {
      debugPrint(
        'AppLockService.authenticateBiometric failed: $error',
      );
      return false;
    }
  }
}

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

final deviceAuthenticatorProvider = Provider<DeviceAuthenticator>(
  (ref) => LocalDeviceAuthenticator(),
);

/// Biometrics or the device passcode (PIN, pattern, password).
///
/// Using the system lock means a forgotten in-app PIN can never lock the
/// person out of their data: the device passcode always works.
abstract interface class DeviceAuthenticator {
  Future<bool> isSupported();
  Future<bool> authenticate(String reason);

  /// Whether a system prompt is on screen. The prompt sends the app to the
  /// background on some devices, which must not count as leaving the app.
  bool get isAuthenticating;
}

class LocalDeviceAuthenticator implements DeviceAuthenticator {
  final _auth = LocalAuthentication();

  @override
  bool isAuthenticating = false;

  @override
  Future<bool> isSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> authenticate(String reason) async {
    isAuthenticating = true;
    try {
      return await _auth.authenticate(localizedReason: reason);
    } on LocalAuthException {
      return false;
    } on PlatformException {
      return false;
    } finally {
      isAuthenticating = false;
    }
  }
}

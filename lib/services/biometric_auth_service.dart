import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

class BiometricAuthResult {
  final bool authenticated;
  final String? message;

  const BiometricAuthResult({
    required this.authenticated,
    this.message,
  });
}

class BiometricAuthService {
  final LocalAuthentication _localAuth;
  final Future<BiometricAuthResult> Function()? overrideAuthenticator;

  BiometricAuthService({
    LocalAuthentication? localAuth,
    this.overrideAuthenticator,
  }) : _localAuth = localAuth ?? LocalAuthentication();

  Future<BiometricAuthResult> authenticateForSuperMode() async {
    if (overrideAuthenticator != null) {
      return overrideAuthenticator!();
    }

    try {
      final isSupported = await _localAuth.isDeviceSupported();
      final canCheckBiometrics = await _localAuth.canCheckBiometrics;

      if (!isSupported && !canCheckBiometrics) {
        return const BiometricAuthResult(
          authenticated: false,
          message:
              'Biometric authentication or device lock is not available on this device.',
        );
      }

      final didAuth = await _localAuth.authenticate(
        localizedReason: 'Authenticate to unlock Super Mode',
        options: const AuthenticationOptions(
          biometricOnly: false,
          stickyAuth: true,
        ),
      );

      if (didAuth) {
        return const BiometricAuthResult(authenticated: true);
      }
      return const BiometricAuthResult(
        authenticated: false,
        message: 'Authentication cancelled.',
      );
    } on PlatformException catch (e) {
      final message = switch (e.code) {
        'NotAvailable' =>
          'Fingerprint or device lock is not available on this phone.',
        'NotEnrolled' =>
          'Set up a fingerprint or screen lock in Android Settings first.',
        'LockedOut' =>
          'Too many failed attempts. Wait a moment and try again.',
        'PermanentlyLockedOut' =>
          'Biometric unlock is locked. Unlock your device with PIN/pattern first.',
        _ => e.message ?? 'Authentication failed.',
      };
      return BiometricAuthResult(authenticated: false, message: message);
    } catch (_) {
      return const BiometricAuthResult(
        authenticated: false,
        message: 'Unable to verify fingerprint right now.',
      );
    }
  }
}

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import 'security_service.dart';

/// BiometricService handles fingerprint and biometric authentication using local_auth.
///
/// Privacy guarantee: Biometric verification is handled strictly by the device's
/// secure hardware enclave. Miora NEVER accesses, processes, or stores biometric data.
class BiometricService {
  final SecurityService _securityService;
  final LocalAuthentication _localAuth;

  BiometricService({
    SecurityService? securityService,
    LocalAuthentication? localAuth,
  }) : _securityService = securityService ?? SecurityService(),
       _localAuth = localAuth ?? LocalAuthentication();

  /// Checks whether biometric hardware is supported on this device.
  Future<bool> isDeviceSupported() async {
    try {
      if (kIsWeb) return false;
      return await _localAuth.isDeviceSupported().timeout(
        const Duration(milliseconds: 150),
        onTimeout: () => false,
      );
    } catch (e) {
      debugPrint('Biometric isDeviceSupported check error: $e');
      return false;
    }
  }

  /// Checks whether the device is capable of checking biometrics.
  Future<bool> canCheckBiometrics() async {
    try {
      if (kIsWeb) return false;
      return await _localAuth.canCheckBiometrics.timeout(
        const Duration(milliseconds: 150),
        onTimeout: () => false,
      );
    } catch (e) {
      debugPrint('Biometric canCheckBiometrics check error: $e');
      return false;
    }
  }

  /// Returns the list of enrolled biometrics on the device (e.g. fingerprint, face).
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      if (kIsWeb) return [];
      return await _localAuth.getAvailableBiometrics().timeout(
        const Duration(milliseconds: 150),
        onTimeout: () => [],
      );
    } catch (e) {
      debugPrint('Biometric getAvailableBiometrics check error: $e');
      return [];
    }
  }

  /// Checks whether biometric authentication is both supported and currently enrolled.
  Future<bool> isBiometricAvailable() async {
    try {
      if (kIsWeb) return false;
      final supported = await _localAuth.isDeviceSupported().timeout(
        const Duration(milliseconds: 150),
        onTimeout: () => false,
      );
      if (!supported) return false;

      final canCheck = await _localAuth.canCheckBiometrics.timeout(
        const Duration(milliseconds: 150),
        onTimeout: () => false,
      );
      if (!canCheck) return false;

      final enrolled = await _localAuth.getAvailableBiometrics().timeout(
        const Duration(milliseconds: 150),
        onTimeout: () => [],
      );
      return enrolled.isNotEmpty;
    } catch (e) {
      debugPrint('Biometric isBiometricAvailable check error: $e');
      return false;
    }
  }

  /// Checks whether the user has enabled biometric unlock in Miora settings.
  Future<bool> isBiometricEnabled() async {
    return await _securityService.isBiometricEnabled();
  }

  /// Enables or disables biometric unlock.
  Future<void> setBiometricEnabled(bool enabled) async {
    await _securityService.setBiometricEnabled(enabled);
  }

  /// Requests biometric verification from the user.
  /// Returns true only if authentication succeeded according to the operating system.
  Future<bool> authenticate({
    String reason = 'Unlock Miora to access your sanctuary',
  }) async {
    try {
      if (kIsWeb) return false;

      final isAvailable = await isBiometricAvailable();
      if (!isAvailable) return false;

      final authenticated = await _localAuth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      return authenticated;
    } on PlatformException catch (e) {
      debugPrint(
        'Biometric PlatformException during auth: ${e.code} - ${e.message}',
      );
      return false;
    } catch (e) {
      debugPrint('Biometric authentication error: $e');
      return false;
    }
  }
}

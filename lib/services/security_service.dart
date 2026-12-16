import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../core/constants/app_constants.dart';
import '../core/security/hash_helper.dart';

/// SecurityService securely handles user authentication credentials,
/// salted hashes, recovery codes, failed unlock backoff, and biometric preferences
/// using encrypted hardware storage (flutter_secure_storage).
///
/// Plaintext PINs, Passwords, Patterns, or Recovery codes are NEVER persisted.
class SecurityService {
  static const String _keyLockType = 'miora_sec_lock_type';
  static const String _keyLockSalt = 'miora_sec_lock_salt';
  static const String _keyLockHash = 'miora_sec_lock_hash';

  static const String _keyRecoverySalt = 'miora_sec_recovery_salt';
  static const String _keyRecoveryHash = 'miora_sec_recovery_hash';

  static const String _keyFailedAttempts = 'miora_sec_failed_attempts';
  static const String _keyLockoutUntil = 'miora_sec_lockout_until';
  static const String _keyBiometricEnabled = 'miora_sec_biometric_enabled';

  final FlutterSecureStorage _secureStorage;

  SecurityService({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ??
            const FlutterSecureStorage(
              aOptions: AndroidOptions(),
              iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
            );

  // =========================================================================
  // 1. PRIMARY LOCK & CREDENTIALS
  // =========================================================================

  /// Saves the user's primary lock credentials using salted SHA-256 hashing.
  Future<void> savePrimaryLock({
    required LockType lockType,
    required String secret,
  }) async {
    final salt = HashHelper.generateSalt();
    final hash = HashHelper.hashWithSalt(secret, salt);

    await _secureStorage.write(key: _keyLockType, value: lockType.name);
    await _secureStorage.write(key: _keyLockSalt, value: salt);
    await _secureStorage.write(key: _keyLockHash, value: hash);
  }

  /// Saves the one-time recovery code using salted SHA-256 hashing.
  Future<void> saveRecoveryCode(String recoveryCode) async {
    final normalized = recoveryCode.replaceAll('-', '').trim().toUpperCase();
    final salt = HashHelper.generateSalt();
    final hash = HashHelper.hashWithSalt(normalized, salt);

    await _secureStorage.write(key: _keyRecoverySalt, value: salt);
    await _secureStorage.write(key: _keyRecoveryHash, value: hash);
  }

  /// Verifies an entered lock secret against the stored salted hash.
  Future<bool> verifyLockSecret(String enteredSecret) async {
    final salt = await _secureStorage.read(key: _keyLockSalt);
    final expectedHash = await _secureStorage.read(key: _keyLockHash);

    if (salt == null || expectedHash == null) {
      return false;
    }

    return HashHelper.verify(enteredSecret, salt, expectedHash);
  }

  /// Verifies an entered recovery code against the stored salted hash.
  Future<bool> verifyRecoveryCode(String enteredCode) async {
    final salt = await _secureStorage.read(key: _keyRecoverySalt);
    final expectedHash = await _secureStorage.read(key: _keyRecoveryHash);

    if (salt == null || expectedHash == null) {
      return false;
    }

    final normalized = enteredCode.replaceAll('-', '').trim().toUpperCase();
    return HashHelper.verify(normalized, salt, expectedHash);
  }

  /// Returns the configured lock type or null if not yet configured.
  Future<LockType?> getLockType() async {
    final typeStr = await _secureStorage.read(key: _keyLockType);
    if (typeStr == null) return null;

    try {
      return LockType.values.byName(typeStr);
    } catch (_) {
      return null;
    }
  }

  /// Checks whether security lock has been successfully configured.
  Future<bool> hasSecuritySetup() async {
    final hash = await _secureStorage.read(key: _keyLockHash);
    return hash != null && hash.isNotEmpty;
  }

  // =========================================================================
  // 2. FAILED ATTEMPTS & BACKOFF LOCKOUT
  // =========================================================================

  /// Returns the number of consecutive failed unlock attempts.
  Future<int> getFailedAttempts() async {
    final str = await _secureStorage.read(key: _keyFailedAttempts);
    return int.tryParse(str ?? '0') ?? 0;
  }

  /// Returns the remaining lockout seconds (0 if not currently locked out).
  Future<int> getRemainingLockoutSeconds() async {
    final untilStr = await _secureStorage.read(key: _keyLockoutUntil);
    if (untilStr == null || untilStr.isEmpty) return 0;

    final lockoutUntil = DateTime.tryParse(untilStr);
    if (lockoutUntil == null) return 0;

    final difference = lockoutUntil.difference(DateTime.now()).inSeconds;
    return difference > 0 ? difference : 0;
  }

  /// Checks if the app is currently in a lockout state.
  Future<bool> isLockedOut() async {
    final remaining = await getRemainingLockoutSeconds();
    return remaining > 0;
  }

  /// Records a failed unlock attempt and calculates progressive backoff if >= 5 failures.
  /// Returns the lockout duration in seconds if lockout was triggered, or 0 if not locked out.
  Future<int> recordFailedAttempt() async {
    final currentAttempts = await getFailedAttempts();
    final newAttempts = currentAttempts + 1;
    await _secureStorage.write(key: _keyFailedAttempts, value: newAttempts.toString());

    int lockoutSeconds = 0;
    if (newAttempts == 5) {
      lockoutSeconds = 30; // 30 seconds after 5 failures
    } else if (newAttempts == 6) {
      lockoutSeconds = 60; // 1 minute after 6 failures
    } else if (newAttempts == 7) {
      lockoutSeconds = 120; // 2 minutes after 7 failures
    } else if (newAttempts >= 8) {
      lockoutSeconds = 300; // 5 minutes max backoff
    }

    if (lockoutSeconds > 0) {
      final lockoutUntil = DateTime.now().add(Duration(seconds: lockoutSeconds));
      await _secureStorage.write(
        key: _keyLockoutUntil,
        value: lockoutUntil.toIso8601String(),
      );
    }

    return lockoutSeconds;
  }

  /// Resets the failed attempts counter and clears any active lockout after successful authentication.
  Future<void> resetFailedAttempts() async {
    await _secureStorage.delete(key: _keyFailedAttempts);
    await _secureStorage.delete(key: _keyLockoutUntil);
  }

  // =========================================================================
  // 3. BIOMETRIC PREFERENCE
  // =========================================================================

  /// Checks whether the user has enabled biometric unlock in Miora.
  Future<bool> isBiometricEnabled() async {
    final val = await _secureStorage.read(key: _keyBiometricEnabled);
    return val == 'true';
  }

  /// Sets whether biometric unlock is enabled.
  Future<void> setBiometricEnabled(bool enabled) async {
    await _secureStorage.write(
      key: _keyBiometricEnabled,
      value: enabled ? 'true' : 'false',
    );
  }

  // =========================================================================
  // 4. RECOVERY & DATA PRESERVATION
  // =========================================================================

  /// Verifies user identity using their chosen hobbies / interests.
  bool verifyHobbies(List<String> userSelected, List<String> profileHobbies) {
    if (profileHobbies.isEmpty) {
      return userSelected.isNotEmpty;
    }
    final selSet = userSelected.map((h) => h.trim().toLowerCase()).toSet();
    final profSet = profileHobbies.map((h) => h.trim().toLowerCase()).toSet();
    final common = selSet.intersection(profSet);
    return common.isNotEmpty;
  }

  /// Updates primary lock credentials and assigns a new recovery code after recovery verification.
  /// CRITICAL: Preserves all user profile info, journal entries, and moods!
  Future<void> updateCredentialsAfterRecovery({
    required LockType newLockType,
    required String newSecret,
    String? newRecoveryCode,
  }) async {
    // 1. Save new primary lock
    await savePrimaryLock(lockType: newLockType, secret: newSecret);

    // 2. Save new recovery code if provided
    if (newRecoveryCode != null && newRecoveryCode.isNotEmpty) {
      await saveRecoveryCode(newRecoveryCode);
    }

    // 3. Reset failed attempts
    await resetFailedAttempts();
  }

  /// Deletes all encrypted credentials (used for factory reset / data wipe).
  Future<void> clearAllSecurityData() async {
    await _secureStorage.deleteAll();
  }
}

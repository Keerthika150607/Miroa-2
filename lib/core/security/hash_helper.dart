import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';

/// HashHelper provides cryptographically secure utilities for:
/// 1. Generating random salts
/// 2. Creating salted SHA-256 hashes of secrets (PIN, Password, Pattern, Recovery code)
/// 3. Generating friendly one-time recovery codes
/// 4. Secure constant-time hash comparison
class HashHelper {
  HashHelper._();

  static final Random _secureRandom = Random.secure();

  /// Generates a cryptographically strong random salt (16 bytes, Base64 encoded).
  static String generateSalt({int length = 16}) {
    final values = List<int>.generate(length, (_) => _secureRandom.nextInt(256));
    return base64UrlEncode(values);
  }

  /// Creates a salted SHA-256 hash from a secret string and a given salt.
  /// Result is returned in hexadecimal format.
  static String hashWithSalt(String secret, String salt) {
    // Combine salt and secret
    final bytes = utf8.encode('$salt:$secret');
    final digest = sha256.convert(bytes);
    return digest.toString();
  }

  /// Verifies if an input secret matches a stored salted hash in constant time.
  static bool verify(String inputSecret, String salt, String expectedHash) {
    final calculatedHash = hashWithSalt(inputSecret, salt);
    return _constantTimeEquals(calculatedHash, expectedHash);
  }

  /// Generates a 12-character formatted recovery code (e.g. "MIOR-7K9P-2X4V").
  /// Excludes confusing characters like 0, O, 1, I.
  static String generateRecoveryCode() {
    const chars = '23456789ABCDEFGHJKLMNPQRSTUVWXYZ';
    String segment(int len) =>
        List.generate(len, (_) => chars[_secureRandom.nextInt(chars.length)]).join();

    return 'MIOR-${segment(4)}-${segment(4)}';
  }

  /// Constant-time string comparison to prevent timing attacks.
  static bool _constantTimeEquals(String a, String b) {
    if (a.length != b.length) {
      return false;
    }
    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return result == 0;
  }
}

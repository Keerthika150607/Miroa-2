import 'package:flutter_test/flutter_test.dart';
import 'package:miora/core/security/hash_helper.dart';

void main() {
  group('HashHelper Unit Tests', () {
    test('generateSalt returns non-empty random string', () {
      final salt1 = HashHelper.generateSalt();
      final salt2 = HashHelper.generateSalt();

      expect(salt1.isNotEmpty, true);
      expect(salt2.isNotEmpty, true);
      expect(salt1 != salt2, true);
    });

    test('hashWithSalt generates predictable hash for same salt and secret', () {
      final salt = HashHelper.generateSalt();
      const secret = '1234';

      final hash1 = HashHelper.hashWithSalt(secret, salt);
      final hash2 = HashHelper.hashWithSalt(secret, salt);

      expect(hash1, hash2);
      expect(hash1.length, 64); // SHA-256 hex string length
    });

    test('verify correctly validates valid and invalid secrets', () {
      final salt = HashHelper.generateSalt();
      const secret = 'MySecurePassword123';
      final hash = HashHelper.hashWithSalt(secret, salt);

      expect(HashHelper.verify(secret, salt, hash), true);
      expect(HashHelper.verify('WrongPassword', salt, hash), false);
    });

    test('generateRecoveryCode matches MIOR-XXXX-XXXX format', () {
      final code = HashHelper.generateRecoveryCode();

      expect(code.startsWith('MIOR-'), true);
      expect(code.length, 14); // MIOR- + 4 + - + 4 = 14 chars
      final regex = RegExp(r'^MIOR-[2-9A-Z]{4}-[2-9A-Z]{4}$');
      expect(regex.hasMatch(code), true);
    });
  });
}

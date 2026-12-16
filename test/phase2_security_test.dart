import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miora/core/constants/app_constants.dart';
import 'package:miora/models/user_profile.dart';
import 'package:miora/services/biometric_service.dart';
import 'package:miora/services/security_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late SecurityService securityService;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    securityService = SecurityService();
  });

  group('Phase 2 Security & Authentication Tests', () {
    test(
      '1. Primary Lock setup & verification (PIN, Password, Pattern)',
      () async {
        // Test PIN
        await securityService.savePrimaryLock(
          lockType: LockType.pin,
          secret: '1234',
        );
        expect(await securityService.getLockType(), LockType.pin);
        expect(await securityService.verifyLockSecret('1234'), true);
        expect(await securityService.verifyLockSecret('9999'), false);

        // Test Password
        await securityService.savePrimaryLock(
          lockType: LockType.password,
          secret: 'Secret@2026',
        );
        expect(await securityService.getLockType(), LockType.password);
        expect(await securityService.verifyLockSecret('Secret@2026'), true);
        expect(await securityService.verifyLockSecret('WrongPass'), false);

        // Test Pattern
        await securityService.savePrimaryLock(
          lockType: LockType.pattern,
          secret: '1-2-3-6-9',
        );
        expect(await securityService.getLockType(), LockType.pattern);
        expect(await securityService.verifyLockSecret('1-2-3-6-9'), true);
        expect(await securityService.verifyLockSecret('1-4-7-8-9'), false);
      },
    );

    test('2. Failed-attempt counter & progressive lockout backoff', () async {
      expect(await securityService.getFailedAttempts(), 0);
      expect(await securityService.isLockedOut(), false);

      // Attempts 1 to 4 should increment counter without triggering lockout
      for (int i = 1; i <= 4; i++) {
        final lockout = await securityService.recordFailedAttempt();
        expect(lockout, 0);
        expect(await securityService.getFailedAttempts(), i);
        expect(await securityService.isLockedOut(), false);
      }

      // 5th failed attempt -> 30s lockout
      final lockout5 = await securityService.recordFailedAttempt();
      expect(lockout5, 30);
      expect(await securityService.getFailedAttempts(), 5);
      expect(await securityService.isLockedOut(), true);
      expect(
        await securityService.getRemainingLockoutSeconds(),
        greaterThan(0),
      );

      // 6th failed attempt -> 60s lockout
      final lockout6 = await securityService.recordFailedAttempt();
      expect(lockout6, 60);

      // 7th failed attempt -> 120s lockout
      final lockout7 = await securityService.recordFailedAttempt();
      expect(lockout7, 120);

      // 8th failed attempt -> 300s (5 min) max backoff
      final lockout8 = await securityService.recordFailedAttempt();
      expect(lockout8, 300);

      // Resetting failed attempts clears counter and lockout
      await securityService.resetFailedAttempts();
      expect(await securityService.getFailedAttempts(), 0);
      expect(await securityService.isLockedOut(), false);
      expect(await securityService.getRemainingLockoutSeconds(), 0);
    });

    test('3. One-Time Recovery Key verification and normalization', () async {
      const recoveryCode = 'MIOR-7K9P-2X4V';
      await securityService.saveRecoveryCode(recoveryCode);

      // Matches exact code
      expect(await securityService.verifyRecoveryCode('MIOR-7K9P-2X4V'), true);

      // Matches lowercase and hyphen-less variations
      expect(await securityService.verifyRecoveryCode('mior-7k9p-2x4v'), true);
      expect(await securityService.verifyRecoveryCode('MIOR7K9P2X4V'), true);
      expect(
        await securityService.verifyRecoveryCode('  mior7k9p2x4v  '),
        true,
      );

      // Rejects invalid codes
      expect(await securityService.verifyRecoveryCode('MIOR-0000-0000'), false);
      expect(await securityService.verifyRecoveryCode('RANDOM-CODE'), false);
    });

    test(
      '4. Data Preservation: Recovery resets lock without losing user data',
      () async {
        // 1. Setup initial user profile and lock
        final initialProfile = UserProfile(
          name: 'Alex Rivera',
          hobbies: ['Reading', 'Yoga', 'Nature Walks'],
          avatarPreset: '🌿 Nature',
          bio: 'Finding peace one breath at a time.',
          createdAt: DateTime.now(),
          isSetupComplete: true,
        );

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('miora_user_profile', initialProfile.toJson());
        await prefs.setBool('miora_onboarding_completed', true);

        await securityService.savePrimaryLock(
          lockType: LockType.pin,
          secret: '1111',
        );
        const oldRecovery = 'MIOR-AAAA-BBBB';
        await securityService.saveRecoveryCode(oldRecovery);

        // Record some failed attempts
        await securityService.recordFailedAttempt();
        await securityService.recordFailedAttempt();
        expect(await securityService.getFailedAttempts(), 2);

        // 2. Perform recovery reset
        const newRecovery = 'MIOR-CCCC-DDDD';
        await securityService.updateCredentialsAfterRecovery(
          newLockType: LockType.password,
          newSecret: 'NewSecurePass99',
          newRecoveryCode: newRecovery,
        );

        // 3. Verify new credentials are active
        expect(await securityService.getLockType(), LockType.password);
        expect(await securityService.verifyLockSecret('NewSecurePass99'), true);
        expect(await securityService.verifyLockSecret('1111'), false);
        expect(await securityService.verifyRecoveryCode(newRecovery), true);
        expect(await securityService.getFailedAttempts(), 0);

        // 4. Verify user data was NOT deleted or corrupted
        final loadedProfileJson = prefs.getString('miora_user_profile');
        expect(loadedProfileJson != null, true);
        final restoredProfile = UserProfile.fromJson(loadedProfileJson!);
        expect(restoredProfile.name, 'Alex Rivera');
        expect(restoredProfile.hobbies, ['Reading', 'Yoga', 'Nature Walks']);
        expect(restoredProfile.avatarPreset, '🌿 Nature');
        expect(restoredProfile.bio, 'Finding peace one breath at a time.');
        expect(restoredProfile.isSetupComplete, true);
        expect(prefs.getBool('miora_onboarding_completed'), true);
      },
    );

    test('5. Biometric toggle persistence', () async {
      expect(await securityService.isBiometricEnabled(), false);
      await securityService.setBiometricEnabled(true);
      expect(await securityService.isBiometricEnabled(), true);
      await securityService.setBiometricEnabled(false);
      expect(await securityService.isBiometricEnabled(), false);
    });

    test(
      '6. Hobbies Security Question verification matches user selections',
      () {
        final savedHobbies = ['Reading', 'Gardening', 'Music'];

        // Correct matching hobby
        expect(securityService.verifyHobbies(['Reading'], savedHobbies), true);
        // Case-insensitive match
        expect(
          securityService.verifyHobbies(['reading', 'music'], savedHobbies),
          true,
        );
        // Partially overlapping selection
        expect(
          securityService.verifyHobbies(['Gaming', 'Gardening'], savedHobbies),
          true,
        );
        // Non-matching selection
        expect(
          securityService.verifyHobbies(['Cooking', 'Running'], savedHobbies),
          false,
        );
        // Empty input selection
        expect(securityService.verifyHobbies([], savedHobbies), false);
      },
    );

    test('7. BiometricService hardware availability checks gracefully handle environment', () async {
      final bioService = BiometricService(securityService: securityService);
      // In non-mobile/test environment, should return false gracefully without throwing
      final isAvail = await bioService.isBiometricAvailable();
      expect(isAvail, isFalse);

      final isSupported = await bioService.isDeviceSupported();
      expect(isSupported, isFalse);

      final biometrics = await bioService.getAvailableBiometrics();
      expect(biometrics, isEmpty);
    });

    test(
      '8. BiometricService enabled state forwards to SecurityService',
      () async {
        final bioService = BiometricService(securityService: securityService);
        expect(await bioService.isBiometricEnabled(), isFalse);

        await bioService.setBiometricEnabled(true);
        expect(await bioService.isBiometricEnabled(), isTrue);
        expect(await securityService.isBiometricEnabled(), isTrue);

        await bioService.setBiometricEnabled(false);
        expect(await bioService.isBiometricEnabled(), isFalse);
      },
    );
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miora/models/user_profile.dart';
import 'package:miora/services/reminder_service.dart';
import 'package:miora/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 5 & 6: ReminderService & UserProfile Settings Tests', () {
    test('1. ReminderService schedule, toggle and time updates', () async {
      final reminderService = await ReminderService.init();

      expect(await reminderService.isReminderEnabled(), isTrue);

      await reminderService.setReminderEnabled(false);
      expect(await reminderService.isReminderEnabled(), isFalse);

      const newTime = TimeOfDay(hour: 21, minute: 30);
      final scheduled = await reminderService.scheduleDailyReminder(newTime);
      expect(scheduled, isTrue);
      expect(await reminderService.isReminderEnabled(), isTrue);

      final retrievedTime = await reminderService.getReminderTime();
      expect(retrievedTime.hour, equals(21));
      expect(retrievedTime.minute, equals(30));
    });

    test('2. UserProfile autoLockSeconds and aiPersonalizationConsent persistence', () async {
      final storage = await StorageService.init();

      final profile = UserProfile(
        name: 'Elena',
        avatarPreset: '🌸 Blossom',
        createdAt: DateTime(2026, 10, 6),
        themePreference: 'dark',
        autoLockSeconds: 60,
        aiPersonalizationConsent: false,
      );

      await storage.saveUserProfile(profile);
      final loaded = storage.loadUserProfile();

      expect(loaded.name, equals('Elena'));
      expect(loaded.avatarPreset, equals('🌸 Blossom'));
      expect(loaded.themePreference, equals('dark'));
      expect(loaded.autoLockSeconds, equals(60));
      expect(loaded.aiPersonalizationConsent, isFalse);
    });
  });
}

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miora/core/theme/app_theme.dart';
import 'package:miora/features/profile/profile_view_screen.dart';
import 'package:miora/features/settings/settings_screen.dart';
import 'package:miora/models/user_profile.dart';
import 'package:miora/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.init();
    await storage.saveUserProfile(UserProfile(
      name: 'Maya',
      avatarPreset: '🌿 Nature',
      bio: 'One step at a time',
      hobbies: ['Music', 'Reading'],
      createdAt: DateTime.now(),
    ));
  });

  testWidgets('Phase 6: ProfileViewScreen renders name, avatar, hobbies, and stats', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ProfileViewScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('My Sanctuary Profile'), findsOneWidget);
    expect(find.text('Maya'), findsOneWidget);
    expect(find.text('"One step at a time"'), findsOneWidget);
    expect(find.text('Music'), findsOneWidget);
    expect(find.text('Reading'), findsOneWidget);
    expect(find.text('Mood Logs'), findsOneWidget);
    expect(find.text('Diary Entries'), findsOneWidget);
    expect(find.text('Support Circle'), findsOneWidget);
  });

  testWidgets('Phase 6: SettingsScreen renders all primary sections', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const SettingsScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('Settings & Preferences'), findsOneWidget);
    expect(find.text('Account & Profile'), findsOneWidget);
    expect(find.text('Privacy & Local Storage'), findsOneWidget);

    final listFinder = find.byType(Scrollable);
    expect(listFinder, findsOneWidget);

    await tester.scrollUntilVisible(find.text('Security & Authentication'), 100.0, scrollable: listFinder);
    expect(find.text('Security & Authentication'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Appearance & Theme'), 100.0, scrollable: listFinder);
    expect(find.text('Appearance & Theme'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Diary Preferences & Reminders'), 100.0, scrollable: listFinder);
    expect(find.text('Diary Preferences & Reminders'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('AI Companion & Reflection'), 100.0, scrollable: listFinder);
    expect(find.text('AI Companion & Reflection'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Support, Safety & About'), 100.0, scrollable: listFinder);
    expect(find.text('Support, Safety & About'), findsOneWidget);
  });
}

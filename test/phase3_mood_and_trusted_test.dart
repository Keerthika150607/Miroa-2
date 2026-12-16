import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miora/core/widgets/mood_card.dart';
import 'package:miora/features/home/home_screen.dart';
import 'package:miora/models/mood_entry.dart';
import 'package:miora/models/trusted_person.dart';
import 'package:miora/models/user_profile.dart';
import 'package:miora/services/mood_service.dart';
import 'package:miora/services/trusted_people_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late MoodService moodService;
  late TrustedPeopleService trustedPeopleService;

  setUp(() async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    moodService = MoodService(prefs);
    trustedPeopleService = TrustedPeopleService(prefs);
  });

  group('Phase 3: Mood Model & Storage Tests', () {
    test('1. MoodEntry serialization and deserialization', () {
      final now = DateTime(2026, 10, 6, 14, 30);
      final entry = MoodEntry(
        id: 'mood-123',
        timestamp: now,
        moodId: 'happy',
        tags: ['Grateful', 'Family', 'Productive'],
        note: 'Had a wonderful and productive morning walk with family!',
      );

      final map = entry.toMap();
      final reconstructed = MoodEntry.fromMap(map);

      expect(reconstructed.id, 'mood-123');
      expect(reconstructed.timestamp, now);
      expect(reconstructed.moodId, 'happy');
      expect(reconstructed.tags, ['Grateful', 'Family', 'Productive']);
      expect(reconstructed.note, 'Had a wonderful and productive morning walk with family!');
      expect(reconstructed.moodItem.label, 'Happy');
      expect(reconstructed.moodItem.emoji, '😊');
    });

    test('2. MoodEntry isToday helper test', () {
      final todayEntry = MoodEntry(
        id: 'today-1',
        timestamp: DateTime.now(),
        moodId: 'calm',
      );
      final pastEntry = MoodEntry(
        id: 'past-1',
        timestamp: DateTime.now().subtract(const Duration(days: 2)),
        moodId: 'sad',
      );

      expect(todayEntry.isToday, true);
      expect(pastEntry.isToday, false);
    });

    test('3. Save, retrieve today, and update same-day mood without duplicate', () async {
      expect(await moodService.getTodayMoodEntry(), isNull);
      expect((await moodService.getMoodEntries()).isEmpty, true);

      // Save initial mood for today
      final entry1 = MoodEntry(
        id: 'mood-today-1',
        timestamp: DateTime.now(),
        moodId: 'calm',
        tags: ['Peaceful'],
        note: 'Feeling quiet and centered.',
      );
      await moodService.saveMoodEntry(entry1);

      var allEntries = await moodService.getMoodEntries();
      expect(allEntries.length, 1);

      final today = await moodService.getTodayMoodEntry();
      expect(today, isNotNull);
      expect(today?.moodId, 'calm');
      expect(today?.note, 'Feeling quiet and centered.');

      // Update check-in later same day -> should update in place
      final entry2 = MoodEntry(
        id: 'mood-today-2',
        timestamp: DateTime.now(),
        moodId: 'happy',
        tags: ['Peaceful', 'Energized'],
        note: 'Evening got even better with friends!',
      );
      await moodService.saveMoodEntry(entry2);

      allEntries = await moodService.getMoodEntries();
      expect(allEntries.length, 1); // Still 1 entry, no duplicate!

      final updatedToday = await moodService.getTodayMoodEntry();
      expect(updatedToday?.moodId, 'happy');
      expect(updatedToday?.note, 'Evening got even better with friends!');
    });

    test('4. Delete mood entry', () async {
      final entry = MoodEntry(
        id: 'mood-to-delete',
        timestamp: DateTime.now(),
        moodId: 'anxious',
        tags: ['Overwhelmed'],
      );
      await moodService.saveMoodEntry(entry);
      var entries = await moodService.getMoodEntries();
      expect(entries.length, 1);

      await moodService.deleteMoodEntry('mood-to-delete');

      entries = await moodService.getMoodEntries();
      expect(entries.isEmpty, true);
    });
  });

  group('Phase 3: Mood History & Weekly Calculations', () {
    test('5. Weekly trend calculation (7 days map)', () async {
      final now = DateTime.now();

      // Save entries across different past days
      final entries = [
        MoodEntry(
          id: 'day-0',
          timestamp: now,
          moodId: 'happy',
        ),
        MoodEntry(
          id: 'day-1',
          timestamp: now.subtract(const Duration(days: 1)),
          moodId: 'calm',
        ),
        MoodEntry(
          id: 'day-2',
          timestamp: now.subtract(const Duration(days: 2)),
          moodId: 'sad',
        ),
        MoodEntry(
          id: 'day-3',
          timestamp: now.subtract(const Duration(days: 3)),
          moodId: 'happy',
        ),
      ];

      for (final e in entries) {
        await moodService.addMoodCheckIn(e);
      }

      final weekMap = await moodService.getLast7DaysMap();
      expect(weekMap.length, 7);

      // Check today is happy
      final todayDate = DateTime(now.year, now.month, now.day);
      expect(weekMap[todayDate]?.moodId, 'happy');

      // Check yesterday is calm
      final yesterday = todayDate.subtract(const Duration(days: 1));
      expect(weekMap[yesterday]?.moodId, 'calm');
    });

    test('6. Weekly reflection summary generated from local data', () async {
      // Empty state summary
      final emptySummary = await moodService.getWeeklyReflectionSummary();
      expect(emptySummary.contains('Check in whenever you feel ready'), true);

      // Add entries: mostly Calm
      final now = DateTime.now();
      await moodService.addMoodCheckIn(
        MoodEntry(id: '1', timestamp: now, moodId: 'calm'),
      );
      await moodService.addMoodCheckIn(
        MoodEntry(id: '2', timestamp: now.subtract(const Duration(days: 1)), moodId: 'calm'),
      );
      await moodService.addMoodCheckIn(
        MoodEntry(id: '3', timestamp: now.subtract(const Duration(days: 2)), moodId: 'happy'),
      );

      final summary = await moodService.getWeeklyReflectionSummary();
      expect(summary.contains('Calm'), true);
      expect(summary.contains('3 times'), true);
    });
  });

  group('Phase 3: Trusted People Support Circle Tests', () {
    test('7. TrustedPerson serialization and initials', () {
      final person = TrustedPerson(
        id: 'tp-1',
        name: 'Sarah Jenkins',
        relationship: 'Best Friend / Sister',
        phoneNumber: '+1-555-0199',
        notes: 'Always here for late night talks',
        createdAt: DateTime(2026, 10, 1),
      );

      final map = person.toMap();
      final reconstructed = TrustedPerson.fromMap(map);

      expect(reconstructed.id, 'tp-1');
      expect(reconstructed.name, 'Sarah Jenkins');
      expect(reconstructed.relationship, 'Best Friend / Sister');
      expect(reconstructed.phoneNumber, '+1-555-0199');
      expect(reconstructed.initials, 'SJ');
    });

    test('8. Trusted people CRUD lifecycle', () async {
      expect((await trustedPeopleService.getTrustedPeople()).isEmpty, true);

      // 1. Add Person 1
      final p1 = TrustedPerson(
        id: 'p1',
        name: 'Alex Rivera',
        relationship: 'Partner',
        phoneNumber: '555-1234',
        notes: 'Call anytime',
      );
      await trustedPeopleService.addTrustedPerson(p1);

      // 2. Add Person 2
      final p2 = TrustedPerson(
        id: 'p2',
        name: 'Dr. Emily Watson',
        relationship: 'Counselor',
        phoneNumber: '555-5678',
      );
      await trustedPeopleService.addTrustedPerson(p2);

      var all = await trustedPeopleService.getTrustedPeople();
      expect(all.length, 2);

      // 3. Update Person 1
      final updatedP1 = p1.copyWith(relationship: 'Life Partner', phoneNumber: '555-9999');
      await trustedPeopleService.updateTrustedPerson(updatedP1);

      all = await trustedPeopleService.getTrustedPeople();
      final fetchedP1 = all.firstWhere((p) => p.id == 'p1');
      expect(fetchedP1.relationship, 'Life Partner');
      expect(fetchedP1.phoneNumber, '555-9999');

      // 4. Delete Person 2
      await trustedPeopleService.deleteTrustedPerson('p2');

      all = await trustedPeopleService.getTrustedPeople();
      expect(all.length, 1);
      expect(all.first.name, 'Alex Rivera');
    });
  });

  group('Phase 3: Home Dashboard Smoke Tests', () {
    testWidgets('9. Home Screen displays greeting, mood check-in options, and quick actions', (WidgetTester tester) async {
      final profile = UserProfile(
        name: 'Maya',
        avatarPreset: '🌿 Nature',
        createdAt: DateTime.now(),
        isSetupComplete: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(useMaterial3: true),
          home: HomeScreen(
            userProfile: profile,
          ),
        ),
      );

      // Pump to trigger initState async loading
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify Greeting with user name
      expect(find.textContaining('Maya'), findsWidgets);

      // Verify Hero CTA "Talk to Miora"
      expect(find.text('Talk to Miora'), findsWidgets);

      // Verify 8 Moods are listed in MoodCard widgets
      for (final mood in MoodItem.allMoods) {
        expect(find.widgetWithText(MoodCard, mood.label), findsOneWidget);
      }

      // Verify Quick Action cards
      expect(find.text('Write in your Diary'), findsOneWidget);
      expect(find.text('Mood History'), findsOneWidget);
      expect(find.text('Trusted People'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);

      // Verify Supportive message / Reflection summary
      expect(find.text('Weekly Emotional Reflection'), findsOneWidget);

      // Verify Privacy Reminder
      expect(find.textContaining('stored privately on your device'), findsOneWidget);
    });

    testWidgets('10. Home Screen interactive mood selection and note input', (WidgetTester tester) async {
      final profile = UserProfile(
        name: 'Jordan',
        avatarPreset: '✨ Sparkle',
        createdAt: DateTime.now(),
        isSetupComplete: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(useMaterial3: true),
          home: HomeScreen(
            userProfile: profile,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Tap 'Calm' mood card
      final calmFinder = find.widgetWithText(MoodCard, 'Calm');
      expect(calmFinder, findsOneWidget);
      await tester.tap(calmFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Check that emotion tags appear for Calm (Peaceful, Relaxed, Mindful, Content, Grounded)
      final peacefulTag = find.text('Peaceful');
      expect(peacefulTag, findsOneWidget);
      expect(find.text('Relaxed'), findsOneWidget);

      // Scroll to tag if necessary and tap 'Peaceful' tag
      await tester.ensureVisible(peacefulTag);
      await tester.tap(peacefulTag);
      await tester.pump();

      // Scroll to Save button if necessary and tap
      final saveButton = find.text('Save Check-in');
      expect(saveButton, findsOneWidget);
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Verify that the entry was saved to local storage
      final prefs = await SharedPreferences.getInstance();
      final freshMoodService = MoodService(prefs);
      final savedMood = await freshMoodService.getTodayMoodEntry();
      expect(savedMood, isNotNull);
      expect(savedMood?.moodId, 'calm');
      expect(savedMood?.tags.contains('Peaceful'), true);
    });
  });
}

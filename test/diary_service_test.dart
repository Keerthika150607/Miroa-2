import 'package:flutter_test/flutter_test.dart';
import 'package:miora/models/diary_entry.dart';
import 'package:miora/models/diary_settings.dart';
import 'package:miora/services/diary_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 5: DiaryEntry & DiarySettings Model Tests', () {
    test('1. DiaryEntry serialization and moodItem getter', () {
      final entry = DiaryEntry(
        id: 'diary-1',
        title: 'Morning Walk by the lake',
        body: 'The air was crisp and peaceful. Felt grounded and at ease.',
        date: DateTime(2026, 10, 6, 8, 30),
        moodId: 'calm',
        tags: ['Nature', 'Peaceful'],
        fontFamily: 'serif',
        createdAt: DateTime(2026, 10, 6, 8, 30),
        updatedAt: DateTime(2026, 10, 6, 8, 30),
      );

      final json = entry.toJson();
      final fromJson = DiaryEntry.fromJson(json);

      expect(fromJson.id, equals('diary-1'));
      expect(fromJson.title, equals('Morning Walk by the lake'));
      expect(fromJson.moodId, equals('calm'));
      expect(fromJson.moodItem?.label, equals('Calm'));
      expect(fromJson.tags, contains('Nature'));
      expect(fromJson.fontFamily, equals('serif'));
      expect(fromJson.formattedDate, equals('Oct 6, 2026'));
    });

    test('2. DiarySettings model serialization & defaults', () {
      const defaultSettings = DiarySettings();
      expect(defaultSettings.fontFamily, equals('handwritten'));
      expect(defaultSettings.fontSize, equals('medium'));
      expect(defaultSettings.lineSpacing, equals('relaxed'));
      expect(defaultSettings.backgroundType, equals('default'));
      expect(defaultSettings.remindersEnabled, isTrue);
      expect(defaultSettings.formattedReminderTime, equals('8:00 PM'));

      final customSettings = defaultSettings.copyWith(
        fontFamily: 'serif',
        fontSize: 'large',
        lineSpacing: 'spacious',
        backgroundType: 'preset',
        backgroundValue: 'rose_scrapbook',
        reminderHour: 9,
        reminderMinute: 15,
      );

      final json = customSettings.toJson();
      final fromJson = DiarySettings.fromJson(json);

      expect(fromJson.fontFamily, equals('serif'));
      expect(fromJson.fontSize, equals('large'));
      expect(fromJson.lineSpacing, equals('spacious'));
      expect(fromJson.backgroundType, equals('preset'));
      expect(fromJson.backgroundValue, equals('rose_scrapbook'));
      expect(fromJson.formattedReminderTime, equals('9:15 AM'));
    });
  });

  group('Phase 5: DiaryService CRUD, Search, and Filtering Tests', () {
    test('3. Diary Entry CRUD lifecycle', () async {
      final service = await DiaryService.init();
      expect(await service.getEntries(), isEmpty);

      final entry1 = DiaryEntry(
        id: 'entry-1',
        title: 'Quiet morning',
        body: 'Enjoyed a warm cup of herbal tea and read 2 chapters.',
        date: DateTime(2026, 10, 6),
        moodId: 'calm',
        tags: ['Reading', 'Morning'],
        createdAt: DateTime(2026, 10, 6),
        updatedAt: DateTime(2026, 10, 6),
      );

      await service.saveEntry(entry1);
      final listAfterSave = await service.getEntries();
      expect(listAfterSave.length, equals(1));
      expect(listAfterSave.first.title, equals('Quiet morning'));

      // Update
      final updated = entry1.copyWith(title: 'Quiet morning with tea');
      await service.updateEntry(updated);
      final retrieved = await service.getEntryById('entry-1');
      expect(retrieved?.title, equals('Quiet morning with tea'));

      // Delete
      await service.deleteEntry('entry-1');
      expect(await service.getEntries(), isEmpty);
    });

    test('4. Supports multiple entries on the same date', () async {
      final service = await DiaryService.init();

      final morningEntry = DiaryEntry(
        id: 'm-1',
        title: 'Morning reflection',
        body: 'Starting the day with gentle breathing.',
        date: DateTime(2026, 10, 6, 8, 0),
        createdAt: DateTime(2026, 10, 6, 8, 0),
        updatedAt: DateTime(2026, 10, 6, 8, 0),
      );

      final eveningEntry = DiaryEntry(
        id: 'e-1',
        title: 'Evening reflection',
        body: 'Winding down after a full day.',
        date: DateTime(2026, 10, 6, 21, 0),
        createdAt: DateTime(2026, 10, 6, 21, 0),
        updatedAt: DateTime(2026, 10, 6, 21, 0),
      );

      await service.saveEntry(morningEntry);
      await service.saveEntry(eveningEntry);

      final todayEntries = await service.getEntries(date: DateTime(2026, 10, 6));
      expect(todayEntries.length, equals(2));
      // Chronologically sorted newest first
      expect(todayEntries.first.id, equals('e-1'));
      expect(todayEntries.last.id, equals('m-1'));
    });

    test('5. Search and filtering by query, mood, and tags', () async {
      final service = await DiaryService.init();

      final entry1 = DiaryEntry(
        id: '1',
        title: 'Painting watercolor landscapes',
        body: 'Mixed soft shades of sage green and coral blue.',
        date: DateTime(2026, 10, 5),
        moodId: 'happy',
        tags: ['Art', 'Creative'],
        createdAt: DateTime(2026, 10, 5),
        updatedAt: DateTime(2026, 10, 5),
      );

      final entry2 = DiaryEntry(
        id: '2',
        title: 'Work deadline pressure',
        body: 'Felt tense during the team meeting.',
        date: DateTime(2026, 10, 6),
        moodId: 'anxious',
        tags: ['Work', 'Stress'],
        createdAt: DateTime(2026, 10, 6),
        updatedAt: DateTime(2026, 10, 6),
      );

      await service.saveEntry(entry1);
      await service.saveEntry(entry2);

      // Search query
      final searchResults = await service.getEntries(query: 'watercolor');
      expect(searchResults.length, equals(1));
      expect(searchResults.first.id, equals('1'));

      // Filter by mood
      final anxiousResults = await service.getEntries(moodId: 'anxious');
      expect(anxiousResults.length, equals(1));
      expect(anxiousResults.first.id, equals('2'));

      // Filter by tag
      final artResults = await service.getEntries(tag: 'Art');
      expect(artResults.length, equals(1));
      expect(artResults.first.id, equals('1'));

      // Unique tags
      final allTags = await service.getAllUniqueTags();
      expect(allTags, containsAll(['Art', 'Creative', 'Stress', 'Work']));
    });

    test('6. DiarySettings persistence via DiaryService', () async {
      final service = await DiaryService.init();

      final initial = await service.getDiarySettings();
      expect(initial.fontFamily, equals('handwritten'));

      final updated = initial.copyWith(
        fontFamily: 'serif',
        showMoodIndicator: false,
      );
      await service.saveDiarySettings(updated);

      final reloaded = await service.getDiarySettings();
      expect(reloaded.fontFamily, equals('serif'));
      expect(reloaded.showMoodIndicator, isFalse);
    });
  });
}

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/mood_entry.dart';

/// MoodService handles local storage, retrieval, and weekly analytics of user mood check-ins.
class MoodService {
  static const String _keyMoodEntries = 'miora_mood_entries';

  final SharedPreferences _prefs;

  MoodService(this._prefs);

  /// Initializes SharedPreferences instance
  static Future<MoodService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return MoodService(prefs);
  }

  /// Saves a mood entry. If a check-in was already made on the exact same date (day),
  /// it updates the existing entry to avoid accidental duplicate clutter.
  Future<void> saveMoodEntry(MoodEntry entry) async {
    final entries = await getMoodEntries();

    // Check if an entry exists for the same calendar date
    final existingIndex = entries.indexWhere((e) =>
        e.timestamp.year == entry.timestamp.year &&
        e.timestamp.month == entry.timestamp.month &&
        e.timestamp.day == entry.timestamp.day);

    if (existingIndex >= 0) {
      entries[existingIndex] = entry;
    } else {
      entries.insert(0, entry);
    }

    await _saveList(entries);
  }

  /// Appends a new mood check-in directly (allowing multiple throughout a day)
  Future<void> addMoodCheckIn(MoodEntry entry) async {
    final entries = await getMoodEntries();
    entries.insert(0, entry);
    await _saveList(entries);
  }

  /// Returns all stored mood entries, sorted newest first
  Future<List<MoodEntry>> getMoodEntries() async {
    final rawJson = _prefs.getString(_keyMoodEntries);
    if (rawJson == null || rawJson.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> list = jsonDecode(rawJson) as List<dynamic>;
      final entries = list
          .map((item) => MoodEntry.fromMap(item as Map<String, dynamic>))
          .toList();
      entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return entries;
    } catch (_) {
      return [];
    }
  }

  /// Returns today's logged mood entry if recorded, otherwise null
  Future<MoodEntry?> getTodayMoodEntry() async {
    final entries = await getMoodEntries();
    final now = DateTime.now();

    try {
      return entries.firstWhere((e) =>
          e.timestamp.year == now.year &&
          e.timestamp.month == now.month &&
          e.timestamp.day == now.day);
    } catch (_) {
      return null;
    }
  }

  /// Returns mood entries for the past 7 days
  Future<List<MoodEntry>> getWeeklyMoodEntries() async {
    final entries = await getMoodEntries();
    final cutoff = DateTime.now().subtract(const Duration(days: 7));
    return entries.where((e) => e.timestamp.isAfter(cutoff)).toList();
  }

  /// Returns a map of the last 7 calendar days (DateTime truncated to date) to MoodEntry?
  Future<Map<DateTime, MoodEntry?>> getLast7DaysMap() async {
    final entries = await getMoodEntries();
    final Map<DateTime, MoodEntry?> result = {};
    final now = DateTime.now();

    for (int i = 6; i >= 0; i--) {
      final targetDate = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      MoodEntry? match;
      try {
        match = entries.firstWhere((e) =>
            e.timestamp.year == targetDate.year &&
            e.timestamp.month == targetDate.month &&
            e.timestamp.day == targetDate.day);
      } catch (_) {
        match = null;
      }
      result[targetDate] = match;
    }

    return result;
  }

  /// Computes a gentle, non-judgmental weekly reflection summary
  Future<String> getWeeklyReflectionSummary() async {
    final weekly = await getWeeklyMoodEntries();
    if (weekly.isEmpty) {
      return 'Check in whenever you feel ready. Every feeling has a safe place here.';
    }

    // Count mood frequencies
    final counts = <String, int>{};
    for (final e in weekly) {
      counts[e.moodId] = (counts[e.moodId] ?? 0) + 1;
    }

    var dominantMood = 'calm';
    var maxCount = 0;
    counts.forEach((mood, count) {
      if (count > maxCount) {
        maxCount = count;
        dominantMood = mood;
      }
    });

    final dominantItem = MoodEntry(
      id: '',
      timestamp: DateTime.now(),
      moodId: dominantMood,
    ).moodItem;

    return 'You checked in ${weekly.length} ${weekly.length == 1 ? 'time' : 'times'} this week. Your primary emotional rhythm was ${dominantItem.label} ${dominantItem.emoji}.';
  }

  /// Deletes a specific mood entry by ID
  Future<void> deleteMoodEntry(String id) async {
    final entries = await getMoodEntries();
    entries.removeWhere((e) => e.id == id);
    await _saveList(entries);
  }

  /// Clears all stored mood entries (for factory reset / wipe data)
  Future<void> clearAllMoods() async {
    await _prefs.remove(_keyMoodEntries);
  }

  Future<void> _saveList(List<MoodEntry> entries) async {
    final list = entries.map((e) => e.toMap()).toList();
    await _prefs.setString(_keyMoodEntries, jsonEncode(list));
  }
}

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/diary_entry.dart';
import '../models/diary_settings.dart';

/// DiaryService handles local CRUD operations, search, date filtering,
/// tag extraction, and customization preferences for private diary entries.
class DiaryService {
  static const String _keyDiaryEntries = 'miora_diary_entries';
  static const String _keyDiarySettings = 'miora_diary_settings';

  final SharedPreferences _prefs;

  DiaryService(this._prefs);

  /// Initializes SharedPreferences instance
  static Future<DiaryService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return DiaryService(prefs);
  }

  // =========================================================================
  // 1. DIARY ENTRIES CRUD
  // =========================================================================

  /// Retrieves all diary entries, with optional filtering by date, tag, mood, or search query.
  Future<List<DiaryEntry>> getEntries({
    DateTime? date,
    String? query,
    String? tag,
    String? moodId,
  }) async {
    final rawJson = _prefs.getString(_keyDiaryEntries);
    if (rawJson == null || rawJson.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> list = jsonDecode(rawJson) as List<dynamic>;
      var entries = list
          .map((item) => DiaryEntry.fromMap(item as Map<String, dynamic>))
          .toList();

      // Filter by specific calendar date
      if (date != null) {
        entries = entries.where((e) =>
            e.date.year == date.year &&
            e.date.month == date.month &&
            e.date.day == date.day).toList();
      }

      // Filter by mood
      if (moodId != null && moodId.isNotEmpty) {
        entries = entries.where((e) =>
            e.moodId?.toLowerCase() == moodId.toLowerCase()).toList();
      }

      // Filter by tag
      if (tag != null && tag.isNotEmpty) {
        entries = entries.where((e) =>
            e.tags.any((t) => t.toLowerCase() == tag.toLowerCase())).toList();
      }

      // Filter by search query (matching title or body)
      if (query != null && query.trim().isNotEmpty) {
        final q = query.trim().toLowerCase();
        entries = entries.where((e) =>
            e.title.toLowerCase().contains(q) ||
            e.body.toLowerCase().contains(q) ||
            e.tags.any((t) => t.toLowerCase().contains(q))).toList();
      }

      // Sort newest first
      entries.sort((a, b) => b.date.compareTo(a.date));
      return entries;
    } catch (_) {
      return [];
    }
  }

  /// Retrieves a single diary entry by ID
  Future<DiaryEntry?> getEntryById(String id) async {
    final entries = await getEntries();
    try {
      return entries.firstWhere((e) => e.id == id);
    } catch (_) {
      return null;
    }
  }

  /// Saves a new diary entry or updates if existing
  Future<void> saveEntry(DiaryEntry entry) async {
    final entries = await getEntries();
    final index = entries.indexWhere((e) => e.id == entry.id);
    if (index >= 0) {
      entries[index] = entry;
    } else {
      entries.insert(0, entry);
    }
    await _saveList(entries);
  }

  /// Updates an existing diary entry
  Future<void> updateEntry(DiaryEntry entry) async {
    await saveEntry(entry);
  }

  /// Deletes a diary entry by ID
  Future<void> deleteEntry(String id) async {
    final entries = await getEntries();
    entries.removeWhere((e) => e.id == id);
    await _saveList(entries);
  }

  /// Retrieves all entries for a specific month
  Future<List<DiaryEntry>> getEntriesForMonth(int year, int month) async {
    final entries = await getEntries();
    return entries
        .where((e) => e.date.year == year && e.date.month == month)
        .toList();
  }

  /// Collects all unique tags used across all diary entries
  Future<List<String>> getAllUniqueTags() async {
    final entries = await getEntries();
    final tagsSet = <String>{};
    for (final e in entries) {
      tagsSet.addAll(e.tags);
    }
    final list = tagsSet.toList();
    list.sort();
    return list;
  }

  /// Clears all diary entries (for wipe/reset data)
  Future<void> clearAllEntries() async {
    await _prefs.remove(_keyDiaryEntries);
  }

  // =========================================================================
  // 2. DIARY SETTINGS & CUSTOMIZATION
  // =========================================================================

  /// Loads user diary preferences (font, size, card theme, reminder)
  Future<DiarySettings> getDiarySettings() async {
    final rawJson = _prefs.getString(_keyDiarySettings);
    if (rawJson == null || rawJson.isEmpty) {
      return const DiarySettings();
    }
    return DiarySettings.fromJson(rawJson);
  }

  /// Saves user diary preferences
  Future<void> saveDiarySettings(DiarySettings settings) async {
    await _prefs.setString(_keyDiarySettings, settings.toJson());
  }

  Future<void> _saveList(List<DiaryEntry> entries) async {
    final list = entries.map((e) => e.toMap()).toList();
    await _prefs.setString(_keyDiaryEntries, jsonEncode(list));
  }
}

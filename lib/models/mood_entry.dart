import 'dart:convert';
import '../core/widgets/mood_card.dart';

/// MoodEntry represents a single emotional state check-in with date, tags, and reflection note.
class MoodEntry {
  final String id;
  final DateTime timestamp;
  final String moodId; // 'happy', 'calm', 'okay', 'bored', 'lonely', 'anxious', 'sad', 'angry'
  final List<String> tags;
  final String note;

  const MoodEntry({
    required this.id,
    required this.timestamp,
    required this.moodId,
    this.tags = const [],
    this.note = '',
  });

  /// Resolves the corresponding MoodItem visual and label definition
  MoodItem get moodItem {
    return MoodItem.allMoods.firstWhere(
      (m) => m.id.toLowerCase() == moodId.toLowerCase(),
      orElse: () => MoodItem.allMoods[1], // Default to Calm
    );
  }

  /// Copies this entry with updated fields
  MoodEntry copyWith({
    String? id,
    DateTime? timestamp,
    String? moodId,
    List<String>? tags,
    String? note,
  }) {
    return MoodEntry(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      moodId: moodId ?? this.moodId,
      tags: tags ?? this.tags,
      note: note ?? this.note,
    );
  }

  /// Converts model to Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'moodId': moodId,
      'tags': tags,
      'note': note,
    };
  }

  /// Creates model from Map
  factory MoodEntry.fromMap(Map<String, dynamic> map) {
    return MoodEntry(
      id: map['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      timestamp: map['timestamp'] != null
          ? DateTime.tryParse(map['timestamp'] as String) ?? DateTime.now()
          : DateTime.now(),
      moodId: map['moodId'] as String? ?? 'calm',
      tags: (map['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
      note: map['note'] as String? ?? '',
    );
  }

  /// JSON serialization
  String toJson() => jsonEncode(toMap());

  /// JSON deserialization
  factory MoodEntry.fromJson(String source) {
    try {
      final map = jsonDecode(source) as Map<String, dynamic>;
      return MoodEntry.fromMap(map);
    } catch (_) {
      return MoodEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        timestamp: DateTime.now(),
        moodId: 'calm',
      );
    }
  }

  /// Checks if entry was recorded today (getter)
  bool get isToday => isTodayDate();

  /// Checks if entry was recorded today (method)
  bool isTodayDate() {
    final now = DateTime.now();
    return timestamp.year == now.year &&
        timestamp.month == now.month &&
        timestamp.day == now.day;
  }
}

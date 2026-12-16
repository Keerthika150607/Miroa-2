import 'dart:convert';
import '../core/widgets/mood_card.dart';

/// DiaryEntry represents a private, encrypted journal entry with date, title, body, optional mood, and tags.
class DiaryEntry {
  final String id;
  final String title;
  final String body;
  final DateTime date;
  final String? moodId; // Optional associated mood id (e.g., 'calm', 'happy', 'anxious')
  final List<String> tags;
  final String themeStyle; // 'default', 'sage', 'lavender', 'cream', 'slate', 'coral'
  final String fontFamily; // 'default', 'serif', 'mono', 'warm'
  final DateTime createdAt;
  final DateTime updatedAt;

  const DiaryEntry({
    required this.id,
    required this.title,
    required this.body,
    required this.date,
    this.moodId,
    this.tags = const [],
    this.themeStyle = 'default',
    this.fontFamily = 'default',
    required this.createdAt,
    required this.updatedAt,
  });

  /// Helper to resolve associated mood item if present
  MoodItem? get moodItem {
    if (moodId == null || moodId!.isEmpty) return null;
    try {
      return MoodItem.allMoods.firstWhere(
        (m) => m.id.toLowerCase() == moodId!.toLowerCase(),
      );
    } catch (_) {
      return null;
    }
  }

  DiaryEntry copyWith({
    String? id,
    String? title,
    String? body,
    DateTime? date,
    String? moodId,
    List<String>? tags,
    String? themeStyle,
    String? fontFamily,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return DiaryEntry(
      id: id ?? this.id,
      title: title ?? this.title,
      body: body ?? this.body,
      date: date ?? this.date,
      moodId: moodId ?? this.moodId,
      tags: tags ?? this.tags,
      themeStyle: themeStyle ?? this.themeStyle,
      fontFamily: fontFamily ?? this.fontFamily,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'body': body,
      'date': date.toIso8601String(),
      'moodId': moodId,
      'tags': tags,
      'themeStyle': themeStyle,
      'fontFamily': fontFamily,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory DiaryEntry.fromMap(Map<String, dynamic> map) {
    return DiaryEntry(
      id: map['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: map['title'] as String? ?? '',
      body: map['body'] as String? ?? '',
      date: map['date'] != null
          ? DateTime.tryParse(map['date'] as String) ?? DateTime.now()
          : DateTime.now(),
      moodId: map['moodId'] as String?,
      tags: (map['tags'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
      themeStyle: map['themeStyle'] as String? ?? 'default',
      fontFamily: map['fontFamily'] as String? ?? 'default',
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  String toJson() => jsonEncode(toMap());

  factory DiaryEntry.fromJson(String source) {
    try {
      final map = jsonDecode(source) as Map<String, dynamic>;
      return DiaryEntry.fromMap(map);
    } catch (_) {
      return DiaryEntry(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: '',
        body: '',
        date: DateTime.now(),
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }
  }

  /// Formatted date string helper
  String get formattedDate {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}

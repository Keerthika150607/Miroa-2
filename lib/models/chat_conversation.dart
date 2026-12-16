import 'dart:convert';
import 'chat_message.dart';

/// ChatReflection stores the user's voluntary post-conversation reflection.
class ChatReflection {
  final String id;
  final String conversationId;
  final DateTime timestamp;
  final String moodAfter; // e.g., 'calm', 'happy', 'okay', 'anxious', 'sad', etc.
  final String whatHelped;
  final String toRemember;
  final String note;

  const ChatReflection({
    required this.id,
    required this.conversationId,
    required this.timestamp,
    required this.moodAfter,
    this.whatHelped = '',
    this.toRemember = '',
    this.note = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'conversationId': conversationId,
      'timestamp': timestamp.toIso8601String(),
      'moodAfter': moodAfter,
      'whatHelped': whatHelped,
      'toRemember': toRemember,
      'note': note,
    };
  }

  factory ChatReflection.fromMap(Map<String, dynamic> map) {
    return ChatReflection(
      id: map['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      conversationId: map['conversationId'] as String? ?? '',
      timestamp: map['timestamp'] != null
          ? DateTime.tryParse(map['timestamp'] as String) ?? DateTime.now()
          : DateTime.now(),
      moodAfter: map['moodAfter'] as String? ?? 'calm',
      whatHelped: map['whatHelped'] as String? ?? '',
      toRemember: map['toRemember'] as String? ?? '',
      note: map['note'] as String? ?? '',
    );
  }

  String toJson() => jsonEncode(toMap());

  factory ChatReflection.fromJson(String source) {
    try {
      final map = jsonDecode(source) as Map<String, dynamic>;
      return ChatReflection.fromMap(map);
    } catch (_) {
      return ChatReflection(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        conversationId: '',
        timestamp: DateTime.now(),
        moodAfter: 'calm',
      );
    }
  }
}

/// ChatConversation represents a saved conversation session with Miora.
class ChatConversation {
  final String id;
  final String title;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<ChatMessage> messages;
  final ChatReflection? reflection;

  const ChatConversation({
    required this.id,
    required this.title,
    required this.createdAt,
    required this.updatedAt,
    this.messages = const [],
    this.reflection,
  });

  ChatConversation copyWith({
    String? id,
    String? title,
    DateTime? createdAt,
    DateTime? updatedAt,
    List<ChatMessage>? messages,
    ChatReflection? reflection,
  }) {
    return ChatConversation(
      id: id ?? this.id,
      title: title ?? this.title,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      messages: messages ?? this.messages,
      reflection: reflection ?? this.reflection,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'messages': messages.map((m) => m.toMap()).toList(),
      'reflection': reflection?.toMap(),
    };
  }

  factory ChatConversation.fromMap(Map<String, dynamic> map) {
    return ChatConversation(
      id: map['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      title: map['title'] as String? ?? 'Conversation with Miora',
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      messages: (map['messages'] as List<dynamic>?)
              ?.map((m) => ChatMessage.fromMap(m as Map<String, dynamic>))
              .toList() ??
          const [],
      reflection: map['reflection'] != null
          ? ChatReflection.fromMap(map['reflection'] as Map<String, dynamic>)
          : null,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory ChatConversation.fromJson(String source) {
    try {
      final map = jsonDecode(source) as Map<String, dynamic>;
      return ChatConversation.fromMap(map);
    } catch (_) {
      return ChatConversation(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: 'Conversation with Miora',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
    }
  }
}

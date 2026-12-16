import 'dart:convert';

/// MessageSender defines who sent the chat message.
enum MessageSender {
  user,
  miora;

  String get displayName {
    switch (this) {
      case MessageSender.user:
        return 'You';
      case MessageSender.miora:
        return 'Miora';
    }
  }
}

/// MessageStatus indicates message delivery state.
enum MessageStatus {
  sending,
  sent,
  failed;
}

/// ChatMessage represents a single message in a conversation with Miora.
class ChatMessage {
  final String id;
  final MessageSender sender;
  final String text;
  final DateTime timestamp;
  final MessageStatus status;
  final bool isSafetyPrompt;

  const ChatMessage({
    required this.id,
    required this.sender,
    required this.text,
    required this.timestamp,
    this.status = MessageStatus.sent,
    this.isSafetyPrompt = false,
  });

  /// Factory helper to create a user message
  factory ChatMessage.user({
    required String text,
    String? id,
    DateTime? timestamp,
    MessageStatus status = MessageStatus.sent,
  }) {
    return ChatMessage(
      id: id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      sender: MessageSender.user,
      text: text,
      timestamp: timestamp ?? DateTime.now(),
      status: status,
    );
  }

  /// Factory helper to create a Miora message
  factory ChatMessage.miora({
    required String text,
    String? id,
    DateTime? timestamp,
    bool isSafetyPrompt = false,
  }) {
    return ChatMessage(
      id: id ?? (DateTime.now().millisecondsSinceEpoch + 1).toString(),
      sender: MessageSender.miora,
      text: text,
      timestamp: timestamp ?? DateTime.now(),
      status: MessageStatus.sent,
      isSafetyPrompt: isSafetyPrompt,
    );
  }

  /// Copies this message with updated fields
  ChatMessage copyWith({
    String? id,
    MessageSender? sender,
    String? text,
    DateTime? timestamp,
    MessageStatus? status,
    bool? isSafetyPrompt,
  }) {
    return ChatMessage(
      id: id ?? this.id,
      sender: sender ?? this.sender,
      text: text ?? this.text,
      timestamp: timestamp ?? this.timestamp,
      status: status ?? this.status,
      isSafetyPrompt: isSafetyPrompt ?? this.isSafetyPrompt,
    );
  }

  /// Converts to Map for serialization
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'sender': sender.name,
      'text': text,
      'timestamp': timestamp.toIso8601String(),
      'status': status.name,
      'isSafetyPrompt': isSafetyPrompt,
    };
  }

  /// Deserializes from Map
  factory ChatMessage.fromMap(Map<String, dynamic> map) {
    return ChatMessage(
      id: map['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      sender: MessageSender.values.firstWhere(
        (s) => s.name == map['sender'],
        orElse: () => MessageSender.miora,
      ),
      text: map['text'] as String? ?? '',
      timestamp: map['timestamp'] != null
          ? DateTime.tryParse(map['timestamp'] as String) ?? DateTime.now()
          : DateTime.now(),
      status: MessageStatus.values.firstWhere(
        (s) => s.name == map['status'],
        orElse: () => MessageStatus.sent,
      ),
      isSafetyPrompt: map['isSafetyPrompt'] as bool? ?? false,
    );
  }

  /// JSON serialization
  String toJson() => jsonEncode(toMap());

  /// JSON deserialization
  factory ChatMessage.fromJson(String source) {
    try {
      final map = jsonDecode(source) as Map<String, dynamic>;
      return ChatMessage.fromMap(map);
    } catch (_) {
      return ChatMessage.miora(text: '');
    }
  }

  bool get isUser => sender == MessageSender.user;
  bool get isMiora => sender == MessageSender.miora;
}

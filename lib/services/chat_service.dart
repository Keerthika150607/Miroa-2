import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/chat_conversation.dart';
import '../models/chat_message.dart';

/// ChatService manages local persistence of chat messages, conversation archives,
/// and post-chat self-reflections.
class ChatService {
  static const String _keyActiveMessages = 'miora_active_chat_messages';
  static const String _keyConversations = 'miora_chat_conversations';
  static const String _keyReflections = 'miora_chat_reflections';

  final SharedPreferences _prefs;

  ChatService(this._prefs);

  /// Initializes SharedPreferences instance
  static Future<ChatService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return ChatService(prefs);
  }

  // =========================================================================
  // 1. ACTIVE CHAT MESSAGES
  // =========================================================================

  /// Loads current active conversation messages
  Future<List<ChatMessage>> getActiveMessages() async {
    final rawJson = _prefs.getString(_keyActiveMessages);
    if (rawJson == null || rawJson.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> list = jsonDecode(rawJson) as List<dynamic>;
      return list
          .map((item) => ChatMessage.fromMap(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Appends a new message to the active conversation
  Future<void> saveActiveMessage(ChatMessage message) async {
    final messages = await getActiveMessages();
    messages.add(message);
    await _saveActiveList(messages);
  }

  /// Updates an existing message (e.g. status change on retry)
  Future<void> updateActiveMessage(ChatMessage message) async {
    final messages = await getActiveMessages();
    final index = messages.indexWhere((m) => m.id == message.id);
    if (index >= 0) {
      messages[index] = message;
      await _saveActiveList(messages);
    }
  }

  /// Clears active conversation messages
  Future<void> clearActiveMessages() async {
    await _prefs.remove(_keyActiveMessages);
  }

  // =========================================================================
  // 2. CONVERSATION SESSIONS & ARCHIVES
  // =========================================================================

  /// Archives the active conversation and clears active messages
  Future<ChatConversation?> archiveActiveConversation({
    String? title,
    ChatReflection? reflection,
  }) async {
    final messages = await getActiveMessages();
    if (messages.isEmpty) return null;

    final firstUserMsg = messages.firstWhere(
      (m) => m.isUser,
      orElse: () => messages.first,
    );

    final autoTitle = title ??
        (firstUserMsg.text.length > 30
            ? '${firstUserMsg.text.substring(0, 30)}...'
            : firstUserMsg.text);

    final conversation = ChatConversation(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: autoTitle.isNotEmpty ? autoTitle : 'Reflection with Miora',
      createdAt: messages.first.timestamp,
      updatedAt: DateTime.now(),
      messages: messages,
      reflection: reflection,
    );

    final conversations = await getSavedConversations();
    conversations.insert(0, conversation);
    await _saveConversationsList(conversations);

    // If a reflection was attached, also save to reflections store
    if (reflection != null) {
      await saveReflection(reflection);
    }

    await clearActiveMessages();
    return conversation;
  }

  /// Returns all past saved conversations
  Future<List<ChatConversation>> getSavedConversations() async {
    final rawJson = _prefs.getString(_keyConversations);
    if (rawJson == null || rawJson.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> list = jsonDecode(rawJson) as List<dynamic>;
      final convos = list
          .map((item) => ChatConversation.fromMap(item as Map<String, dynamic>))
          .toList();
      convos.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
      return convos;
    } catch (_) {
      return [];
    }
  }

  /// Deletes a saved conversation by ID
  Future<void> deleteConversation(String id) async {
    final convos = await getSavedConversations();
    convos.removeWhere((c) => c.id == id);
    await _saveConversationsList(convos);
  }

  // =========================================================================
  // 3. REFLECTIONS STORAGE
  // =========================================================================

  /// Saves a standalone or post-chat reflection
  Future<void> saveReflection(ChatReflection reflection) async {
    final reflections = await getReflections();
    reflections.insert(0, reflection);
    final list = reflections.map((r) => r.toMap()).toList();
    await _prefs.setString(_keyReflections, jsonEncode(list));
  }

  /// Returns all stored post-chat reflections
  Future<List<ChatReflection>> getReflections() async {
    final rawJson = _prefs.getString(_keyReflections);
    if (rawJson == null || rawJson.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> list = jsonDecode(rawJson) as List<dynamic>;
      return list
          .map((item) => ChatReflection.fromMap(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Clears all stored chat data (for factory reset / wipe data)
  Future<void> clearAllChatData() async {
    await _prefs.remove(_keyActiveMessages);
    await _prefs.remove(_keyConversations);
    await _prefs.remove(_keyReflections);
  }

  Future<void> _saveActiveList(List<ChatMessage> messages) async {
    final list = messages.map((m) => m.toMap()).toList();
    await _prefs.setString(_keyActiveMessages, jsonEncode(list));
  }

  Future<void> _saveConversationsList(List<ChatConversation> convos) async {
    final list = convos.map((c) => c.toMap()).toList();
    await _prefs.setString(_keyConversations, jsonEncode(list));
  }
}

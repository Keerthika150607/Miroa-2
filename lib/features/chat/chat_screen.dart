import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/sanctuary_background.dart';
import '../../models/chat_message.dart';
import '../../models/mood_entry.dart';
import '../../models/user_profile.dart';
import '../../services/ai_service.dart';
import '../../services/chat_service.dart';
import '../../services/mood_service.dart';
import '../../services/storage_service.dart';
import '../trusted_people/trusted_people_screen.dart';
import 'chat_history_screen.dart';
import 'post_chat_reflection_dialog.dart';

/// ChatScreen delivers the core AI companion conversation experience.
/// Safe, private, empathetic, non-judgmental, with instant support circle integration,
/// short natural responses, and post-chat reflection.
class ChatScreen extends StatefulWidget {
  final AiService? aiService;

  const ChatScreen({super.key, this.aiService});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late final AiService _aiService;
  ChatService? _chatService;
  UserProfile? _userProfile;
  MoodEntry? _todayMood;
  List<MoodEntry> _recentMoods = [];

  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<ChatMessage> _messages = [];
  bool _isLoading = true;
  bool _isThinking = false;
  bool _isRemoteModelActive = false;
  String? _errorMessage;

  final List<String> _quickStarters = [
    "How are you feeling?",
    "I had a difficult day.",
    "I just want to talk.",
    "I feel stressed.",
  ];

  @override
  void initState() {
    super.initState();
    _aiService = widget.aiService ?? LocalAiService();
    _initChat();
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _initChat() async {
    setState(() => _isLoading = true);

    final chatService = await ChatService.init();
    final storageService = await StorageService.init();
    final moodService = await MoodService.init();
    final isRemote = await AiService.isUsingRemoteModel();

    final messages = await chatService.getActiveMessages();
    final profile = storageService.loadUserProfile();
    final todayMood = await moodService.getTodayMoodEntry();
    final recentMoods = await moodService.getWeeklyMoodEntries();

    if (mounted) {
      setState(() {
        _chatService = chatService;
        _userProfile = profile;
        _todayMood = todayMood;
        _recentMoods = recentMoods;
        _messages = messages;
        _isRemoteModelActive = isRemote;
        _isLoading = false;
      });

      _scrollToBottom();
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  Future<void> _sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _isThinking) return;

    _textController.clear();
    setState(() {
      _errorMessage = null;
      _isThinking = true;
    });

    final userMsg = ChatMessage.user(text: trimmed);
    setState(() {
      _messages.add(userMsg);
    });
    _scrollToBottom();

    await _chatService?.saveActiveMessage(userMsg);

    try {
      final isDistress = _aiService.isDistressPrompt(trimmed);
      final responseText = await _aiService.generateResponse(
        prompt: trimmed,
        history: _messages,
        userProfile: _userProfile,
        currentMood: _todayMood,
        recentMoods: _recentMoods,
      );

      final mioraMsg = ChatMessage.miora(
        text: responseText,
        isSafetyPrompt: isDistress,
      );

      if (mounted) {
        setState(() {
          _messages.add(mioraMsg);
          _isThinking = false;
        });
        _scrollToBottom();
      }

      await _chatService?.saveActiveMessage(mioraMsg);
    } catch (e) {
      if (mounted) {
        setState(() {
          _isThinking = false;
          _errorMessage = "Couldn't send message. Tap to retry.";
        });
      }
    }
  }

  Future<void> _retryMessage(ChatMessage msg) async {
    setState(() {
      _errorMessage = null;
      _isThinking = true;
    });

    try {
      final isDistress = _aiService.isDistressPrompt(msg.text);
      final responseText = await _aiService.generateResponse(
        prompt: msg.text,
        history: _messages,
        userProfile: _userProfile,
        currentMood: _todayMood,
        recentMoods: _recentMoods,
      );

      final mioraMsg = ChatMessage.miora(
        text: responseText,
        isSafetyPrompt: isDistress,
      );

      if (mounted) {
        setState(() {
          _messages.add(mioraMsg);
          _isThinking = false;
        });
        _scrollToBottom();
      }

      await _chatService?.saveActiveMessage(mioraMsg);
    } catch (_) {
      if (mounted) {
        setState(() {
          _isThinking = false;
          _errorMessage = 'Retry failed. Check your network or try later.';
        });
      }
    }
  }

  Future<void> _clearChat() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Conversation?'),
        content: const Text(
          'This will clear active messages from your screen. You can always start a new reflection.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );

    if (shouldClear == true) {
      await _chatService?.clearActiveMessages();
      setState(() {
        _messages.clear();
      });
    }
  }

  Future<void> _endAndReflect() async {
    final reflection = await PostChatReflectionDialog.show(
      context,
      conversationId: 'chat-${DateTime.now().millisecondsSinceEpoch}',
    );
    if (reflection != null && _chatService != null) {
      await _chatService!.saveReflection(reflection);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Reflection saved to your private journal history.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showSafetySOSDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.health_and_safety_outlined, color: AppColors.warning),
            SizedBox(width: 8),
            Text('Crisis & Safety Support'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'If you or someone you care about is experiencing immediate emotional distress, free support is available 24/7:',
                style: TextStyle(fontSize: 13, height: 1.4),
              ),
              SizedBox(height: 12),
              Text(
                '• 988 Suicide & Crisis Lifeline: Call or text 988 (US & Canada)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              SizedBox(height: 6),
              Text(
                '• Crisis Text Line: Text HOME to 741741',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              SizedBox(height: 6),
              Text(
                '• International Emergencies: Dial 112 or 911',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              SizedBox(height: 12),
              Text(
                'Miora is an AI companion, not a licensed medical professional or crisis service. Please reach out to real people who care about you.',
                style: TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const TrustedPeopleScreen()),
              );
            },
            child: const Text('Trusted People Circle'),
          ),
        ],
      ),
    );
  }

  String _formatTimestamp(DateTime dt) {
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  String _getWelcomingGreeting() {
    final name = _userProfile?.name.isNotEmpty == true
        ? _userProfile!.name
        : 'friend';
    if (_todayMood != null) {
      final moodLabel = _todayMood!.moodItem.label.toLowerCase();
      final noteSnippet = _todayMood!.note.isNotEmpty
          ? ' ("${_todayMood!.note}")'
          : '';
      return "Hello $name. I'm right here with you. I noticed you checked in feeling $moodLabel today$noteSnippet. How are you holding up right now?";
    }
    return "Hello $name. I'm right here with you. How are you feeling today?";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SanctuaryBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark
                      ? AppColors.darkPrimaryContainer
                      : AppColors.lightPrimaryContainer,
                ),
                child: Center(
                  child: Icon(
                    Icons.spa_rounded,
                    size: 20,
                    color: isDark
                        ? AppColors.darkPrimary
                        : AppColors.lightPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Miora',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        'Safe & Private Companion',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontSize: 11.5,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'End & Reflect',
              icon: const Icon(Icons.favorite_outline_rounded),
              onPressed: _endAndReflect,
            ),
            IconButton(
              tooltip: 'History',
              icon: const Icon(Icons.history_rounded),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ChatHistoryScreen()),
                );
              },
            ),
            IconButton(
              tooltip: 'Clear Chat',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _messages.isNotEmpty ? _clearChat : null,
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : Column(
                      children: [
                        // Chat Message Area
                        Expanded(
                          child: ListView(
                            controller: _scrollController,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 18.0,
                              vertical: 14.0,
                            ),
                            children: [
                              // Privacy notice pill
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF1B2722)
                                              .withValues(alpha: 0.8)
                                        : Colors.white.withValues(alpha: 0.85),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isDark
                                          ? AppColors.darkBorder
                                          : AppColors.lightBorder,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        (_isRemoteModelActive
                                            ? Icons.cloud_done_rounded
                                            : Icons.lock_outline_rounded),
                                        size: 13,
                                        color: isDark
                                            ? AppColors.darkSecondary
                                            : AppColors.lightSecondary,
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          _isRemoteModelActive
                                              ? 'Gemini AI active. Diary entries stay strictly private on device.'
                                              : 'Conversations stay private on your device.',
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: isDark
                                                ? AppColors.darkSecondary
                                                : AppColors.lightSecondary,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              const SizedBox(height: 16),

                              // Welcoming Introductory Bubble
                              _buildMioraBubble(
                                context,
                                message: _getWelcomingGreeting(),
                                time: 'Just now',
                              ),

                              const SizedBox(height: 16),

                              // Render message history
                              ..._messages.map((msg) {
                                if (msg.isUser) {
                                  return _buildUserBubble(context, msg);
                                } else {
                                  return _buildMioraBubble(
                                    context,
                                    message: msg.text,
                                    time: _formatTimestamp(msg.timestamp),
                                    isSafetyPrompt: msg.isSafetyPrompt,
                                  );
                                }
                              }),

                              // Thinking / Typing Indicator
                              if (_isThinking) ...[
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12.0),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 32,
                                        height: 32,
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? AppColors.darkPrimaryContainer
                                              : AppColors.lightPrimaryContainer,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Center(
                                          child: Icon(
                                            Icons.spa_rounded,
                                            size: 16,
                                            color: isDark
                                                ? AppColors.darkPrimary
                                                : AppColors.lightPrimary,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isDark
                                              ? const Color(0xFF1B2722)
                                                    .withValues(alpha: 0.85)
                                              : Colors.white.withValues(
                                                  alpha: 0.9,
                                                ),
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              'Miora is listening',
                                              style: TextStyle(
                                                fontSize: 12.5,
                                                fontStyle: FontStyle.italic,
                                                color: isDark
                                                    ? AppColors
                                                          .darkTextSecondary
                                                    : AppColors
                                                          .lightTextSecondary,
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            SizedBox(
                                              width: 12,
                                              height: 12,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: isDark
                                                    ? AppColors.darkPrimary
                                                    : AppColors.lightPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],

                              // Error Banner
                              if (_errorMessage != null) ...[
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 8.0,
                                  ),
                                  child: Center(
                                    child: Text(
                                      _errorMessage!,
                                      style: const TextStyle(
                                        color: AppColors.error,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ),
                              ],

                              const SizedBox(height: 10),
                            ],
                          ),
                        ),

                        // Quick Starter Prompts (Show when messages are empty/few)
                        if (_messages.isEmpty) ...[
                          Container(
                            height: 44,
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                              ),
                              itemCount: _quickStarters.length,
                              separatorBuilder: (context, index) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, idx) {
                                final starter = _quickStarters[idx];
                                return ActionChip(
                                  label: Text(starter),
                                  backgroundColor: isDark
                                      ? const Color(0xFF1F2E27)
                                            .withValues(alpha: 0.85)
                                      : Colors.white.withValues(alpha: 0.88),
                                  side: BorderSide(
                                    color: isDark
                                        ? const Color(0xFF86CCA9)
                                              .withValues(alpha: 0.3)
                                        : AppColors.lightBorder,
                                  ),
                                  labelStyle: TextStyle(
                                    fontSize: 12.5,
                                    color: isDark
                                        ? AppColors.darkTextPrimary
                                        : AppColors.lightTextPrimary,
                                    fontWeight: FontWeight.w500,
                                  ),
                                  onPressed: () => _sendMessage(starter),
                                );
                              },
                            ),
                          ),
                        ],

                        // Chat Input Bar (Translucent glassmorphic)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16.0,
                            vertical: 10.0,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF131D19)
                                      .withValues(alpha: 0.90)
                                : Colors.white.withValues(alpha: 0.92),
                            border: Border(
                              top: BorderSide(
                                color: isDark
                                    ? AppColors.darkBorder
                                    : AppColors.lightBorder,
                                width: 1,
                              ),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _textController,
                                  minLines: 1,
                                  maxLines: 4,
                                  textCapitalization:
                                      TextCapitalization.sentences,
                                  decoration: InputDecoration(
                                    hintText: 'Share what is on your mind...',
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 14,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(24),
                                      borderSide: BorderSide(
                                        color: isDark
                                            ? AppColors.darkBorder
                                            : AppColors.lightBorder,
                                      ),
                                    ),
                                  ),
                                  onSubmitted: (val) => _sendMessage(val),
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton.filled(
                                style: IconButton.styleFrom(
                                  backgroundColor: isDark
                                      ? AppColors.darkPrimary
                                      : AppColors.lightPrimary,
                                  foregroundColor: isDark
                                      ? const Color(0xFF0D241C)
                                      : Colors.white,
                                  padding: const EdgeInsets.all(13),
                                ),
                                onPressed: _isThinking
                                    ? null
                                    : () => _sendMessage(_textController.text),
                                icon: const Icon(Icons.send_rounded, size: 20),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUserBubble(BuildContext context, ChatMessage msg) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (msg.status == MessageStatus.failed) ...[
                IconButton(
                  tooltip: 'Retry',
                  icon: const Icon(
                    Icons.refresh_rounded,
                    color: AppColors.error,
                    size: 20,
                  ),
                  onPressed: () => _retryMessage(msg),
                ),
              ],
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkPrimary
                        : AppColors.lightPrimary,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(20),
                      bottomLeft: Radius.circular(20),
                      bottomRight: Radius.circular(4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        msg.text,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isDark
                              ? const Color(0xFF0D241C)
                              : Colors.white,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatTimestamp(msg.timestamp),
                        style: TextStyle(
                          fontSize: 10,
                          color: isDark
                              ? const Color(0xFF0D241C).withValues(alpha: 0.7)
                              : Colors.white.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMioraBubble(
    BuildContext context, {
    required String message,
    required String time,
    bool isSafetyPrompt = false,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkPrimaryContainer
                  : AppColors.lightPrimaryContainer,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                Icons.spa_rounded,
                size: 16,
                color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: isSafetyPrompt
                    ? (isDark
                          ? AppColors.darkAccentContainer.withValues(alpha: 0.7)
                          : AppColors.lightAccentContainer)
                    : (isDark
                          ? const Color(0xFF1B2722).withValues(alpha: 0.85)
                          : Colors.white.withValues(alpha: 0.92)),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                  bottomLeft: Radius.circular(4),
                  bottomRight: Radius.circular(20),
                ),
                border: Border.all(
                  color: isSafetyPrompt
                      ? AppColors.lightAccent.withValues(alpha: 0.5)
                      : (isDark
                            ? AppColors.darkBorder.withValues(alpha: 0.6)
                            : AppColors.lightBorder.withValues(alpha: 0.8)),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    message,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark
                          ? AppColors.darkTextPrimary
                          : AppColors.lightTextPrimary,
                      height: 1.5,
                    ),
                  ),
                  if (isSafetyPrompt) ...[
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.error,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: _showSafetySOSDialog,
                      icon: const Icon(Icons.shield_outlined, size: 16),
                      label: const Text('View 24/7 Helplines'),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Text(
                    time,
                    style: TextStyle(
                      fontSize: 10,
                      color: isDark
                          ? AppColors.darkTextTertiary
                          : AppColors.lightTextTertiary,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

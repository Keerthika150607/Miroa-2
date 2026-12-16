import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/chat_message.dart';
import '../models/mood_entry.dart';
import '../models/user_profile.dart';

/// Abstract interface for AI companion services.
abstract class AiService {
  Future<String> generateResponse({
    required String prompt,
    required List<ChatMessage> history,
    UserProfile? userProfile,
    MoodEntry? currentMood,
    List<MoodEntry>? recentMoods,
  });

  bool isDistressPrompt(String text);

  static const String keyGeminiApiKey = 'miora_gemini_api_key';

  static Future<String?> getStoredApiKey() async {
    // 1. Environment define at build or run time (--dart-define=GEMINI_API_KEY=...)
    const envKey = String.fromEnvironment('GEMINI_API_KEY');
    if (envKey.trim().isNotEmpty) {
      return envKey.trim();
    }

    // 2. OS environment variable (Desktop / local dev)
    try {
      final osEnv = Platform.environment['GEMINI_API_KEY'];
      if (osEnv != null && osEnv.trim().isNotEmpty) {
        return osEnv.trim();
      }
    } catch (_) {}

    // 3. Persistent user preference from Settings
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(keyGeminiApiKey);
  }

  static Future<void> setStoredApiKey(String? key) async {
    final prefs = await SharedPreferences.getInstance();
    if (key == null || key.trim().isEmpty) {
      await prefs.remove(keyGeminiApiKey);
    } else {
      await prefs.setString(keyGeminiApiKey, key.trim());
    }
  }

  static Future<bool> isUsingRemoteModel() async {
    const backendUrl = String.fromEnvironment('AI_BACKEND_URL');
    if (backendUrl.trim().isNotEmpty) return true;
    final key = await getStoredApiKey();
    return key != null && key.isNotEmpty;
  }
}

enum _UserLanguage {
  english,
  tenglish, // Romanized Telugu
  teluguScript,
  telEnglishMixed,
  hindi,
  hinglish,
  tamil,
  tanglish,
  spanish,
  french,
  german,
  arabic,
}

/// SmartAiService coordinates between the optional Google Gemini Generative AI API
/// and the comprehensive, context-aware Local Intelligent AI Companion Engine.
class LocalAiService implements AiService {
  // Key safety trigger phrases that indicate severe distress or immediate danger
  static const List<String> _distressKeywords = [
    'suicide',
    'kill myself',
    'end my life',
    'want to die',
    'hurt myself',
    'self harm',
    'cutting myself',
    'no reason to live',
    'give up on life',
    'better off without me',
  ];

  static int _rotationSeed = 0;

  @override
  bool isDistressPrompt(String text) {
    final lower = text.toLowerCase();
    return _distressKeywords.any((keyword) => lower.contains(keyword));
  }

  @override
  Future<String> generateResponse({
    required String prompt,
    required List<ChatMessage> history,
    UserProfile? userProfile,
    MoodEntry? currentMood,
    List<MoodEntry>? recentMoods,
  }) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty) {
      return "I'm right here whenever you'd like to talk.";
    }

    // 1. SAFETY & CRISIS CHECK: Highest Priority
    if (isDistressPrompt(trimmed)) {
      return "I hear how much pain you are carrying right now, and you are not alone.\n\n"
          "Please reach out to a trusted person or free 24/7 support:\n"
          "• Suicide & Crisis Lifeline: Call or text 988 (US/Canada)\n"
          "• Crisis Text Line: Text HOME to 741741\n"
          "• UK Lifeline: Call 111 or 116 123 (Samaritans)\n"
          "• Emergency: 911 (US) or 112 (EU/Global)\n\n"
          "Your life has immense value. Please check your Trusted People circle in Miora.";
    }

    // 2. REMOTE GEMINI API / BACKEND PROXY (If configured)
    final storedKey = await AiService.getStoredApiKey();
    const backendUrl = String.fromEnvironment('AI_BACKEND_URL');
    if ((storedKey != null && storedKey.isNotEmpty) || backendUrl.isNotEmpty) {
      try {
        final remoteResponse = await _callGeminiApi(
          apiKey: storedKey ?? '',
          backendUrl: backendUrl.isNotEmpty ? backendUrl : null,
          prompt: trimmed,
          history: history,
          userProfile: userProfile,
          currentMood: currentMood,
          recentMoods: recentMoods,
        );
        if (remoteResponse != null && remoteResponse.trim().isNotEmpty) {
          return remoteResponse.trim();
        }
      } catch (e) {
        debugPrint(
          'Remote AI model call failed, falling back to local engine: $e',
        );
      }
    }

    // 3. INTELLIGENT LOCAL CONVERSATIONAL ENGINE
    // Brief natural typing latency (120-180ms)
    await Future.delayed(const Duration(milliseconds: 140));
    return _generateLocalIntelligentResponse(
      prompt: trimmed,
      history: history,
      userProfile: userProfile,
      currentMood: currentMood,
      recentMoods: recentMoods,
    );
  }

  /// Real multilingual AI integration (Google Gemini / Secure backend proxy)
  Future<String?> _callGeminiApi({
    required String apiKey,
    String? backendUrl,
    required String prompt,
    required List<ChatMessage> history,
    UserProfile? userProfile,
    MoodEntry? currentMood,
    List<MoodEntry>? recentMoods,
  }) async {
    final client = HttpClient();
    client.connectionTimeout = const Duration(seconds: 15);

    try {
      final userName =
          userProfile?.name.isNotEmpty == true &&
              (userProfile?.aiPersonalizationConsent ?? true)
          ? userProfile!.name
          : '';

      final moodContext = currentMood != null
          ? "Their logged mood today is '${currentMood.moodId}' (${currentMood.note.isNotEmpty ? currentMood.note : 'no note'}). "
          : '';

      final systemInstruction =
          "You are Miora, an emotionally attuned, compassionate companion in a private sanctuary app. "
          "${userName.isNotEmpty ? 'The user prefers to be called $userName. ' : ''}"
          "$moodContext\n"
          "CONVERSATION RULES:\n"
          "1. AUTOMATIC LANGUAGE DETECTION & MATCHING:\n"
          "   - Automatically detect the language of every user message. Never require manual selection.\n"
          "   - If the user types Telugu using English letters (Romanized Telugu / Tenglish, like 'naku badha ga undhi', 'can you talk in telugu', 'ninna cheppina problem gurthunda?'), reply in natural, warm Romanized Telugu.\n"
          "   - If the user types in Telugu script (తెలుగు), reply in Telugu script.\n"
          "   - If the user speaks English, reply in English.\n"
          "   - If the user mixes Telugu and English (code-switching), naturally match that mixed style.\n"
          "   - If the user switches languages between messages, switch automatically in the next reply.\n"
          "   - If the user asks 'can you talk in telugu', reply in Romanized Telugu: 'Avunu, Telugu lone maatladukundham. Em maatladali anukuntunnav?'\n"
          "   - If the user asks 'Naku English lo cheppu' or 'I want to talk in English now', reply in English: 'Sure, we can talk in English! What is on your mind? I'm right here with you.'\n"
          "   - Match other languages (Hindi, Hinglish, Tamil, Tanglish, Spanish, etc.) naturally.\n"
          "2. ANSWER THE ACTUAL QUESTION DIRECTLY:\n"
          "   - Understand the user's latest message and answer its actual meaning.\n"
          "   - Do not return generic responses or repetitive boilerplate.\n"
          "   - Do not simply repeat, quote, or rephrase the user's message.\n"
          "   - Avoid irrelevant motivational quotes and robotic phrases.\n"
          "   - For factual or technical questions (e.g. 'What is Python?', 'What is machine learning?', 'How can I prepare for an interview?'), provide clear, accurate, concise explanations without turning them into emotional therapy.\n"
          "   - Remember relevant earlier messages in the current conversation so follow-ups make sense (e.g. 'Explain it with an example' following 'What is Python?').\n"
          "   - If a question is unclear, ask ONE short clarification instead of guessing.\n"
          "   - Do not pretend to have live internet access if unavailable.\n"
          "3. NATURAL EMOTIONAL SUPPORT:\n"
          "   - Usually respond in 1 to 3 concise, human-sounding sentences.\n"
          "   - Acknowledge feelings naturally without generic clichés like starting every line with 'I hear you.'\n"
          "   - Distinguish different feelings (feeling bad, feeling low, feeling tired, anxiety, anger, sadness) and respond specifically to each.\n"
          "   - Ask ONE relevant question at a time to understand the situation before giving suggestions.\n"
          "   - When appropriate, ask whether the user wants suggestions or just someone to listen.\n"
          "   - Never assume the cause of the user's feelings.\n"
          "   - Be empathetic without claiming to be human or a licensed therapist. Do not encourage emotional dependency.\n"
          "   - Diary entries are strictly private and never part of chat.";

      // Build contents array ensuring strictly alternating turns
      final priorHistory =
          history.isNotEmpty &&
              history.last.isUser &&
              history.last.text.trim() == prompt.trim()
          ? history.sublist(0, history.length - 1)
          : history;

      final contents = <Map<String, dynamic>>[];
      final recentHistory = priorHistory.length > 10
          ? priorHistory.sublist(priorHistory.length - 10)
          : priorHistory;

      for (final msg in recentHistory) {
        if (msg.text.trim().isEmpty) continue;
        final role = msg.isUser ? 'user' : 'model';

        if (contents.isNotEmpty && contents.last['role'] == role) {
          final parts = contents.last['parts'] as List<dynamic>;
          parts.add({'text': msg.text});
        } else {
          contents.add({
            'role': role,
            'parts': [
              {'text': msg.text},
            ],
          });
        }
      }

      // Ensure first turn is from user
      while (contents.isNotEmpty && contents.first['role'] == 'model') {
        contents.removeAt(0);
      }

      // Ensure last turn before prompt is from model if not empty
      if (contents.isNotEmpty && contents.last['role'] == 'user') {
        contents.add({
          'role': 'model',
          'parts': [
            {'text': 'Understood. Please continue.'},
          ],
        });
      }

      // Append current user prompt
      contents.add({
        'role': 'user',
        'parts': [
          {'text': prompt},
        ],
      });

      // 1. Try secure backend proxy if configured
      if (backendUrl != null && backendUrl.isNotEmpty) {
        try {
          final uri = Uri.parse(backendUrl);
          final request = await client.postUrl(uri);
          request.headers.set('Content-Type', 'application/json');
          if (apiKey.isNotEmpty) {
            request.headers.set('Authorization', 'Bearer $apiKey');
          }
          final payload = {
            'systemInstruction': systemInstruction,
            'contents': contents,
            'prompt': prompt,
          };
          request.write(jsonEncode(payload));
          final response = await request.close();
          if (response.statusCode == 200) {
            final responseBody = await response.transform(utf8.decoder).join();
            final jsonMap = jsonDecode(responseBody);
            if (jsonMap is Map<String, dynamic>) {
              final reply =
                  jsonMap['reply'] ?? jsonMap['response'] ?? jsonMap['text'];
              if (reply is String && reply.trim().isNotEmpty) {
                return reply.trim();
              }
            }
          }
        } catch (e) {
          debugPrint('Backend proxy call failed: $e');
        }
      }

      if (apiKey.isEmpty) return null;

      final body = {
        'systemInstruction': {
          'parts': [
            {'text': systemInstruction},
          ],
        },
        'contents': contents,
        'generationConfig': {'temperature': 0.7, 'maxOutputTokens': 400},
      };

      final models = ['gemini-1.5-flash', 'gemini-2.0-flash', 'gemini-1.5-pro'];

      for (final model in models) {
        try {
          final uri = Uri.parse(
            'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=$apiKey',
          );
          final request = await client.postUrl(uri);
          request.headers.set('Content-Type', 'application/json');
          request.write(jsonEncode(body));
          final response = await request.close();

          if (response.statusCode == 200) {
            final responseBody = await response.transform(utf8.decoder).join();
            final jsonMap = jsonDecode(responseBody) as Map<String, dynamic>;
            final candidates = jsonMap['candidates'] as List<dynamic>?;
            if (candidates != null && candidates.isNotEmpty) {
              final content = candidates[0]['content'] as Map<String, dynamic>?;
              final parts = content?['parts'] as List<dynamic>?;
              if (parts != null && parts.isNotEmpty) {
                final text = parts[0]['text'] as String?;
                if (text != null && text.trim().isNotEmpty) {
                  return text.trim();
                }
              }
            }
          } else {
            final errBody = await response.transform(utf8.decoder).join();
            debugPrint(
              'Gemini API $model returned ${response.statusCode}: $errBody',
            );
          }
        } catch (e) {
          debugPrint('Error calling Gemini model $model: $e');
          continue;
        }
      }
      return null;
    } catch (e) {
      debugPrint('Gemini API call failed: $e');
      return null;
    } finally {
      client.close();
    }
  }

  /// Comprehensive Local Intelligent Companion Engine
  String _generateLocalIntelligentResponse({
    required String prompt,
    required List<ChatMessage> history,
    UserProfile? userProfile,
    MoodEntry? currentMood,
    List<MoodEntry>? recentMoods,
  }) {
    _rotationSeed++;
    final seed = (_rotationSeed + prompt.length + history.length) & 0x7FFFFFFF;
    final lower = prompt.toLowerCase().trim();

    final userName =
        (userProfile?.name.isNotEmpty == true &&
            (userProfile?.aiPersonalizationConsent ?? true))
        ? userProfile!.name
        : '';
    final nameGreeting = userName.isNotEmpty ? '$userName, ' : '';

    // Extract prior messages excluding the current prompt
    final priorHistory =
        history.isNotEmpty &&
            history.last.isUser &&
            history.last.text.trim() == prompt.trim()
        ? history.sublist(0, history.length - 1)
        : history;

    // =========================================================================
    // 1. LANGUAGE RESOLUTION (AUTOMATIC DETECTION & SWITCHING)
    // =========================================================================
    final activeLanguage = _resolveActiveLanguage(prompt, lower, priorHistory);

    // =========================================================================
    // 2. MEMORY & CONVERSATION HISTORY QUESTIONS (e.g. "ninna cheppina problem gurthunda?")
    // =========================================================================
    if (_isMemoryOrHistoryQuestion(lower)) {
      return _handleMemoryQuestion(activeLanguage, priorHistory, prompt);
    }

    // =========================================================================
    // 3. EXPLICIT LANGUAGE SWITCH REQUESTS
    // =========================================================================
    if (_isExplicitTeluguRequest(lower)) {
      if (activeLanguage == _UserLanguage.teluguScript) {
        return "అవును, తెలుగులోనే మాట్లాడుకుందాం. ఏమి మాట్లాడాలి అనుకుంటున్నారు?";
      }
      return "Avunu, Telugu lone maatladukundham. Em maatladali anukuntunnav?";
    }

    if (_isExplicitEnglishRequest(lower)) {
      return "Sure, we can talk in English! What is on your mind? I'm right here with you.";
    }

    // =========================================================================
    // 3.5 CONTEXTUAL FOLLOW-UP (e.g. "Explain it with an example.")
    // =========================================================================
    final contextualAnswer = _resolveContextualFollowUp(
      prompt: prompt,
      lower: lower,
      activeLanguage: activeLanguage,
      history: priorHistory,
    );
    if (contextualAnswer != null) {
      return contextualAnswer;
    }

    // =========================================================================
    // 4. NON-ENGLISH HANDLER (TELUGU, HINDI, TAMIL, SPANISH, ETC.)
    // =========================================================================
    if (activeLanguage != _UserLanguage.english) {
      final multiLangResponse = _handleNonEnglishResponse(
        activeLanguage,
        lower,
        prompt,
        nameGreeting,
        seed,
        currentMood,
        priorHistory,
      );
      if (multiLangResponse != null) {
        return multiLangResponse;
      }
    }

    // =========================================================================
    // 5. CONVERSATIONAL CONTINUITY (Affirmations, follow-ups from history)
    // =========================================================================
    final followUpResponse = _handleConversationalContinuity(
      lower,
      priorHistory,
      nameGreeting,
      seed,
    );
    if (followUpResponse != null) {
      return followUpResponse;
    }

    // =========================================================================
    // 6. GREETINGS (Simple, warm 1-2 sentence messages)
    // =========================================================================
    if (_isGreeting(lower)) {
      return _generateGreetingResponse(
        nameGreeting,
        currentMood != null,
        currentMood?.moodId.toLowerCase() ?? '',
        currentMood?.note.trim() ?? '',
        seed,
      );
    }

    if (lower == 'how are you' ||
        lower == 'how are you doing' ||
        lower == "how're you") {
      final intros = [
        "I'm feeling calm and glad to be here with you. How are you holding up today?",
        "I'm doing well, thank you for asking. What's on your mind right now?",
        "I'm right here with a listening heart. How has your day treated you so far?",
      ];
      return intros[seed % intros.length];
    }

    if (lower.contains('thank you') ||
        lower.contains('thanks') ||
        lower.contains('appreciate you')) {
      final thanksReplies = [
        "You are so welcome 💖 I'm always right here whenever you need a listening ear.",
        "Anytime. You did something great by checking in with yourself today.",
        "Always here for you. Take gentle care of yourself.",
      ];
      return thanksReplies[seed % thanksReplies.length];
    }

    // =========================================================================
    // 7. FACTUAL & KNOWLEDGE QUESTIONS (e.g. "What is Python?")
    // =========================================================================
    final factualAnswer = _answerFactualOrKnowledgeQuestion(
      prompt: prompt,
      lower: lower,
      activeLanguage: activeLanguage,
      history: priorHistory,
    );
    if (factualAnswer != null) {
      return factualAnswer;
    }

    // =========================================================================
    // 8. ENTERTAINMENT, RELAXATION & EXERCISES
    // =========================================================================
    if (lower.contains('joke') ||
        lower.contains('make me laugh') ||
        lower.contains('something funny')) {
      return _getRandomJoke(seed);
    }

    if (lower.contains('story') ||
        lower.contains('bedtime story') ||
        lower.contains('tell me a tale')) {
      return _getRandomStory(seed, userName);
    }

    if (lower.contains('quote') ||
        lower.contains('inspiration') ||
        lower.contains('wisdom') ||
        lower.contains('motivate me')) {
      return _getRandomQuote(seed);
    }

    if (lower.contains('riddle') ||
        lower.contains('brain teaser') ||
        lower.contains('puzzle')) {
      return _getRandomRiddle(seed);
    }

    if (lower.contains('bored') ||
        lower.contains('what can i do') ||
        lower.contains('fun ideas')) {
      return _getBoredomIdeas();
    }

    if (lower.contains('fact') ||
        lower.contains('trivia') ||
        lower.contains('something interesting')) {
      return _getRandomFact(seed);
    }

    if (lower.contains('journal prompt') ||
        lower.contains('what should i write') ||
        lower.contains('diary prompt')) {
      return _getRandomJournalPrompt(seed);
    }

    if (lower.contains('breathing') ||
        lower.contains('breathe') ||
        lower.contains('4-7-8') ||
        lower.contains('box breathing')) {
      return "Let's do a quick breathing exercise together:\n"
          "Inhale slowly for 4 counts, hold gently for 4, and exhale smoothly for 4. Repeat this twice. How does your chest feel?";
    }

    if (lower.contains('grounding') || lower.contains('5-4-3-2-1')) {
      return "Take a slow breath with me. Look around and name 3 things you can see right now. What is the first thing your eyes land on?";
    }

    // =========================================================================
    // 9. USER PROFILE HOBBIES CONTEXT (Respect consent)
    // =========================================================================
    if (userProfile != null &&
        userProfile.hobbies.isNotEmpty &&
        userProfile.aiPersonalizationConsent) {
      for (final hobby in userProfile.hobbies) {
        if (lower.contains(hobby.toLowerCase())) {
          return "I'd love to talk about $hobby! What have you been creating or thinking about lately?";
        }
      }
    }

    // =========================================================================
    // 10. DETECT EMOTIONS & EMOTIONAL QUESTIONS
    // =========================================================================
    final detectedEmotion = _detectEmotionalState(lower);
    final isQuestion = _isQuestionPrompt(lower, prompt);

    // Questions about feelings (e.g. "Why do I feel sad?", "How to calm down?")
    if (isQuestion && detectedEmotion != null) {
      final emotionQuestionAnswer = _answerEmotionQuestion(
        prompt: prompt,
        lower: lower,
        emotion: detectedEmotion,
        nameGreeting: nameGreeting,
        seed: seed,
      );
      if (emotionQuestionAnswer != null) {
        return emotionQuestionAnswer;
      }
    }

    // Common wellness domain questions (Sleep, Study, Focus, Friend conflict)
    final domainResponse = _matchDomainKnowledge(lower, nameGreeting, seed);
    if (domainResponse != null) {
      return domainResponse;
    }

    // General questions
    if (isQuestion) {
      return _synthesizeNaturalQuestionAnswer(
        prompt: prompt,
        lower: lower,
        seed: seed,
      );
    }

    // Direct emotion sharing (Acknowledge feeling naturally + ONE gentle question)
    if (detectedEmotion != null) {
      return _generateEmotionVentingResponse(
        emotion: detectedEmotion,
        prompt: prompt,
        lower: lower,
        seed: seed,
        history: priorHistory,
      );
    }

    // General statement sharing (Warm, natural reflection without robotic boilerplate)
    return _synthesizeNaturalStatementResponse(
      prompt: prompt,
      lower: lower,
      seed: seed,
      history: priorHistory,
    );
  }

  /// Resolves follow-ups and example requests that depend on recent conversational context
  String? _resolveContextualFollowUp({
    required String prompt,
    required String lower,
    required _UserLanguage activeLanguage,
    required List<ChatMessage> history,
  }) {
    final isFollowUpRequest =
        lower.contains('example') ||
        lower.contains('explain it') ||
        lower.contains('tell me more') ||
        lower.contains('how does it work') ||
        lower == 'explain' ||
        lower.contains('give an example') ||
        lower.contains('show me an example') ||
        lower.contains('show an example') ||
        lower.startsWith('explain it') ||
        lower == 'explain it with an example' ||
        lower == 'explain it with an example.';

    if (!isFollowUpRequest || history.isEmpty) return null;

    // Search prior messages in reverse for the most recent technical or knowledge subject
    String? recentTopic;
    for (int i = history.length - 1; i >= 0; i--) {
      final text = history[i].text.toLowerCase();
      if (text.contains('python')) {
        recentTopic = 'python';
        break;
      } else if (text.contains('machine learning') ||
          text.contains('what is ml')) {
        recentTopic = 'machine_learning';
        break;
      } else if (text.contains('interview')) {
        recentTopic = 'interview';
        break;
      } else if (text.contains('flutter')) {
        recentTopic = 'flutter';
        break;
      } else if (text.contains('dart')) {
        recentTopic = 'dart';
        break;
      } else if (text.contains('photosynthesis')) {
        recentTopic = 'photosynthesis';
        break;
      } else if (text.contains('coding') || text.contains('programming')) {
        recentTopic = 'coding';
        break;
      }
    }

    if (recentTopic == 'python') {
      if (activeLanguage == _UserLanguage.tenglish ||
          activeLanguage == _UserLanguage.telEnglishMixed) {
        return "Python ki simple example idhi:\n\n```python\n# Greeting in Python\nname = 'Miora'\nprint(f'Hello, {name}!')\n```\nIkkada `print()` ane function text ni screen meeda display chesthundhi. Python syntax chala clean ga, English chadivinatte untundhi.";
      }
      if (activeLanguage == _UserLanguage.teluguScript) {
        return "పైథాన్‌లో ఒక సాధారణ ఉదాహరణ:\n\n```python\nname = 'Miora'\nprint(f'Hello, {name}!')\n```\nఇక్కడ `print()` ఫంక్షన్ సందేశాన్ని తెరపై చూపిస్తుంది. పైథాన్ కోడ్ రాయడం చాలా సులభం.";
      }
      return "Here is a simple example in Python:\n\n```python\n# Simple greeting in Python\nname = 'Miora'\nprint(f'Hello, {name}!')\n```\nIn this example, `print()` outputs the message to the screen. Python's clear syntax allows you to write readable code in just a couple of lines!";
    }

    if (recentTopic == 'machine_learning') {
      return "Here is a simple example of machine learning:\nAn email spam filter is trained on thousands of emails labeled as 'spam' or 'inbox'. Rather than relying on rigid rules, the model discovers subtle patterns on its own and accurately flags new incoming emails.";
    }

    if (recentTopic == 'interview') {
      return "For example in an interview, when asked 'Tell me about a difficult problem you solved':\nUse the STAR method:\n- Situation: Our service faced performance issues under heavy load.\n- Task: Optimize database query latency.\n- Action: Added indexed lookups and cached frequent queries.\n- Result: Reduced latency by 60% with zero downtime.";
    }

    if (recentTopic == 'flutter') {
      return "Here is a simple example in Flutter:\n\n```dart\nText(\n  'Hello, Miora!',\n  style: TextStyle(fontSize: 18),\n)\n```\nIn Flutter, the user interface is composed by nesting declarative widgets like this.";
    }

    return null;
  }

  // ===========================================================================
  // MEMORY & CONVERSATION HISTORY HANDLING
  // ===========================================================================

  static bool _isMemoryOrHistoryQuestion(String lower) {
    return lower.contains('gurthunda') ||
        lower.contains('gurthu undha') ||
        lower.contains('gurthundha') ||
        lower.contains('cheppina problem') ||
        lower.contains('cheppindi gurthunda') ||
        lower.contains('ninna cheppina') ||
        lower.contains('mundhu cheppina') ||
        lower.contains('do you remember') ||
        lower.contains('remember what i told') ||
        lower.contains('remember my problem') ||
        lower.contains('what did i say earlier') ||
        lower.contains('yesterday\'s problem') ||
        lower.contains('past problem');
  }

  String _handleMemoryQuestion(
    _UserLanguage lang,
    List<ChatMessage> history,
    String prompt,
  ) {
    // Inspect history for prior user messages
    final previousUserMsgs = history
        .where(
          (m) =>
              m.isUser &&
              m.text.trim().isNotEmpty &&
              m.text.trim() != prompt.trim(),
        )
        .toList();

    String? foundProblem;
    for (int i = previousUserMsgs.length - 1; i >= 0; i--) {
      final text = previousUserMsgs[i].text.trim();
      final textLower = text.toLowerCase();
      if (textLower.contains('badha') ||
          textLower.contains('tension') ||
          textLower.contains('problem') ||
          textLower.contains('sad') ||
          textLower.contains('stress') ||
          textLower.contains('work') ||
          textLower.contains('office') ||
          textLower.contains('hurt') ||
          textLower.contains('anxious') ||
          textLower.contains('kopam') ||
          textLower.contains('fight')) {
        foundProblem = text;
        break;
      }
    }

    if (lang == _UserLanguage.teluguScript) {
      if (foundProblem != null) {
        return "అవును, ఇంతకుముందు మీరు '$foundProblem' గురించి చెప్పారు కదా. దాని గురించే ఇప్పుడు మాట్లాడాలనుకుంటున్నారా?";
      }
      return "నిన్న చెప్పిన సమస్య గురించి నాకు ఇప్పుడు యాక్టివ్ చాట్‌లో రికార్డు లేదు. కానీ మీరు చెప్పాలనుకుంటే చెప్పండి, నేను శ్రద్ధగా వింటాను.";
    }

    if (lang == _UserLanguage.tenglish ||
        lang == _UserLanguage.telEnglishMixed) {
      if (foundProblem != null) {
        return "Avunu, mundhu nuvvu '$foundProblem' gurinchi cheppavu kada. Dani gurinche na ippudu maatladali anukuntunnav?";
      }
      return "Ninna cheppina problem gurinchi naaku active chat lo gurthuledu. Em jarigindo cheppalanipisthe cheppu, nenu vintanu.";
    }

    // English fallback
    if (foundProblem != null) {
      return "Yes, earlier in our chat you mentioned: '$foundProblem'. Is that what is still on your mind?";
    }
    return "I don't have access to what was mentioned yesterday because previous conversations aren't stored in our active chat memory. If you'd like to share it again, I'm right here to listen.";
  }

  // ===========================================================================
  // LANGUAGE RESOLUTION ENGINE (AUTOMATIC DETECTION & FLUID SWITCHING)
  // ===========================================================================

  static _UserLanguage _resolveActiveLanguage(
    String prompt,
    String lower,
    List<ChatMessage> history,
  ) {
    // 1. Explicit switch commands take precedence
    if (_isExplicitEnglishRequest(lower)) return _UserLanguage.english;
    if (_isExplicitTeluguRequest(lower)) return _UserLanguage.tenglish;
    if (lower.contains('hindi me') ||
        lower.contains('talk in hindi') ||
        lower.contains('speak in hindi')) {
      return _UserLanguage.hinglish;
    }
    if (lower.contains('tamil la') ||
        lower.contains('talk in tamil') ||
        lower.contains('speak in tamil')) {
      return _UserLanguage.tanglish;
    }
    if (lower.contains('en español') ||
        lower.contains('habla español') ||
        lower.contains('talk in spanish')) {
      return _UserLanguage.spanish;
    }

    // 2. Detect script in current prompt
    final trimmed = prompt.trim();
    if (RegExp(r'[\u0C00-\u0C7F]').hasMatch(trimmed)) {
      return _UserLanguage.teluguScript;
    }
    if (RegExp(r'[\u0B80-\u0BFF]').hasMatch(trimmed)) {
      return _UserLanguage.tamil;
    }
    if (RegExp(r'[\u0900-\u097F]').hasMatch(trimmed)) {
      return _UserLanguage.hindi;
    }
    if (RegExp(r'[\u0600-\u06FF]').hasMatch(trimmed)) {
      return _UserLanguage.arabic;
    }

    final words = lower
        .split(RegExp(r'[^\w]+'))
        .where((w) => w.isNotEmpty)
        .toSet();

    // 3. Detect Romanized Telugu (Tenglish)
    const tenglishRoots = {
      'badha',
      'baadha',
      'badhaga',
      'baadhaga',
      'edupu',
      'undhi',
      'vundhi',
      'undha',
      'unnanu',
      'unnav',
      'unnara',
      'untundi',
      'vuntundi',
      'vasthundhi',
      'vastundi',
      'vasthundi',
      'vasthunna',
      'vastunna',
      'vasthunda',
      'naku',
      'naaku',
      'neeku',
      'nenu',
      'chepu',
      'cheppu',
      'cheppandi',
      'cheppalanipisthe',
      'cheppina',
      'cheppanu',
      'cheppav',
      'cheptava',
      'ela',
      'chala',
      'chaala',
      'ayindhi',
      'ayyindi',
      'ayindi',
      'emayindi',
      'emayindhi',
      'jarigindhi',
      'jarigindi',
      'enduku',
      'matladu',
      'matladali',
      'mataladitha',
      'matladitha',
      'matladukundham',
      'matladukundaam',
      'vintanu',
      'vintunnanu',
      'vintunna',
      'telugu',
      'telugulo',
      'telugulone',
      'bagunnara',
      'bagunnanu',
      'kopam',
      'bhayangaa',
      'bayam',
      'bhayam',
      'anipisthondi',
      'anipistondi',
      'anipisthundi',
      'eppudu',
      'kadhu',
      'kaadhu',
      'kastam',
      'kashtam',
      'chudu',
      'istha',
      'ontari',
      'ontarithanam',
      'chiraaku',
      'deni',
      'gurinchi',
      'asalu',
      'ayyo',
      'amma',
      'kuda',
      'kooda',
      'ledu',
      'leydhu',
      'ledhu',
      'kavali',
      'padakandi',
      'thappu',
      'todu',
      'thodu',
      'roju',
      'gadusthondi',
      'gadichindi',
      'gurthunda',
      'gurthu',
      'ninna',
      'repu',
      'enti',
      'emiti',
      'emi',
      'chesavu',
      'chesanu',
      'chestunnav',
      'chesko',
      'cheyali',
      'telusa',
      'teliyadu',
      'teliyatledu',
      'ardham',
      'konchem',
      'koddiga',
      'bale',
      'manchi',
      'inka',
      'ippudu',
      'evaru',
      'ekkadiki',
      'mari',
      'kada',
      'gadha',
    };

    final hasTenglishKeyword = words.any((w) => tenglishRoots.contains(w));
    final hasTeluguParticle =
        (words.contains('ga') || words.contains('lo')) &&
        (words.contains('tension') ||
            words.contains('badha') ||
            words.contains('office') ||
            words.contains('problem') ||
            words.contains('hurt') ||
            words.contains('stress') ||
            words.contains('happy'));

    if (hasTenglishKeyword || hasTeluguParticle) {
      return _UserLanguage.tenglish;
    }

    // 4. Detect Hinglish
    const hinglishRoots = {
      'namaste',
      'kaise',
      'kya',
      'haal',
      'dukhi',
      'pareshan',
      'gussa',
      'akela',
      'neend',
      'theek',
      'shukriya',
      'dhanyawad',
      'madad',
      'dard',
      'bahut',
      'bohot',
      'bohut',
      'lag raha',
      'samajh',
      'mujhe',
      'bura',
      'hoon',
      'hun',
      'hai',
      'hain',
      'bolo',
      'main',
      'mein',
      'aaj',
      'yaar',
      'kuch',
      'nhi',
      'nahi',
      'kyun',
      'kyu',
      'kaisa',
      'mera',
      'meri',
      'mere',
      'bhi',
      'raha',
      'rahi',
      'rahe',
    };
    if (words.contains('namaste') ||
        words.contains('kaise') ||
        words.contains('mujhe') ||
        words.contains('bahut') ||
        words.contains('bohot') ||
        words.contains('bohut') ||
        (words.contains('hoon') &&
            (words.contains('main') ||
                words.contains('sad') ||
                words.contains('aaj'))) ||
        words.intersection(hinglishRoots).length >= 2) {
      return _UserLanguage.hinglish;
    }

    // 5. Detect Tanglish
    const tanglishRoots = {
      'vanakkam',
      'epdi',
      'irukinga',
      'irukka',
      'kavalai',
      'sandhosham',
      'romba',
      'bayam',
      'kovam',
      'thookam',
      'nandri',
      'kashtama',
      'valikuthu',
      'naan',
      'pesunga',
      'irukken',
    };
    if (words.contains('vanakkam') ||
        words.contains('romba') ||
        words.contains('irukken') ||
        words.intersection(tanglishRoots).length >= 2) {
      return _UserLanguage.tanglish;
    }

    // 6. Detect Spanish
    const spanishRoots = {
      'hola',
      'estoy',
      'triste',
      'tengo',
      'miedo',
      'gracias',
      'ayuda',
      'ansiedad',
      'enojado',
      'solo',
      'cansado',
      'feliz',
      'siento',
      'por qué',
    };
    if ((words.contains('estoy') && words.contains('triste')) ||
        (words.contains('como') && words.contains('estas')) ||
        words.intersection(spanishRoots).length >= 2) {
      return _UserLanguage.spanish;
    }

    // 7. Detect French & German
    if (words.contains('bonjour') ||
        (words.contains('je') && words.contains('suis'))) {
      return _UserLanguage.french;
    }
    if (words.contains('hallo') ||
        (words.contains('ich') && words.contains('bin'))) {
      return _UserLanguage.german;
    }

    // 8. Session Language Continuity (ONLY for short ambiguous neutral tokens like 'yes', 'ok', 'no')
    const neutralShortTokens = {
      'yes',
      'yeah',
      'yup',
      'sure',
      'ok',
      'okay',
      'no',
      'nope',
      'hmmm',
      'hmm',
      'idk',
    };
    if (neutralShortTokens.contains(lower) && history.isNotEmpty) {
      for (int i = history.length - 1; i >= 0; i--) {
        final msg = history[i];
        if (msg.isUser && msg.text.trim().isNotEmpty) {
          final histLower = msg.text.toLowerCase();
          if (RegExp(r'[\u0C00-\u0C7F]').hasMatch(msg.text)) {
            return _UserLanguage.teluguScript;
          }
          final histWords = histLower
              .split(RegExp(r'[^\w]+'))
              .where((w) => w.isNotEmpty)
              .toSet();
          if (histWords.any((w) => tenglishRoots.contains(w))) {
            return _UserLanguage.tenglish;
          }
          if (histWords.intersection(hinglishRoots).length >= 2) {
            return _UserLanguage.hinglish;
          }
          if (histWords.intersection(spanishRoots).length >= 2) {
            return _UserLanguage.spanish;
          }
          break;
        }
      }
    }

    return _UserLanguage.english;
  }

  static bool _isExplicitEnglishRequest(String lower) {
    return lower.contains('i want to talk in english') ||
        lower.contains('talk in english now') ||
        lower.contains('naku english lo') ||
        lower.contains('english lo cheppu') ||
        lower.contains('english please') ||
        lower.contains('speak in english') ||
        lower.contains('talk in english') ||
        lower.contains('in english please') ||
        lower.contains('can you speak english') ||
        lower.contains('can you talk in english') ||
        lower.contains('can we talk in english');
  }

  static bool _isExplicitTeluguRequest(String lower) {
    return lower.contains('can you talk in telugu') ||
        lower.contains('can you speak in telugu') ||
        lower.contains('can we talk in telugu') ||
        lower.contains('talk in telugu') ||
        lower.contains('speak in telugu') ||
        lower.contains('telugu lo') ||
        lower.contains('telugulo') ||
        lower.contains('telugulone') ||
        lower.contains('telugu lone') ||
        lower.contains('telugu please') ||
        lower.contains('matladu') ||
        lower.contains('matladukundham') ||
        lower.contains('mataladitha');
  }

  // ===========================================================================
  // MULTILINGUAL SHORT & SIMPLE RESPONSES
  // ===========================================================================

  String? _handleNonEnglishResponse(
    _UserLanguage lang,
    String lower,
    String prompt,
    String nameGreeting,
    int seed,
    MoodEntry? currentMood,
    List<ChatMessage> history,
  ) {
    // 1. ROMANIZED TELUGU (TENGLISH)
    if (lang == _UserLanguage.tenglish ||
        lang == _UserLanguage.telEnglishMixed) {
      // Direct request to talk in Telugu
      if (_isExplicitTeluguRequest(lower)) {
        return "Avunu, Telugu lone maatladukundham. Em maatladali anukuntunnav?";
      }

      // Sadness & crying
      if (lower.contains('badha') ||
          lower.contains('baadha') ||
          lower.contains('edupu') ||
          lower.contains('kastam') ||
          lower.contains('kashtam') ||
          lower.contains('sad') ||
          lower.contains('pain') ||
          lower.contains('crying')) {
        return "Ayyo, em ayindhi? Enduku antha badhaga undhi? Cheppalanipisthe em jarigindo cheppu, nenu vintanu.";
      }

      // Code-mixing with interview or office tension
      if (lower.contains('interview') &&
          (lower.contains('tension') ||
              lower.contains('bayam') ||
              lower.contains('bhayam') ||
              lower.contains('undhi'))) {
        return "Interview gurinchi tension padakandi, adi chala natural. Ekkada struggle anipisthondi, em prepare ayyaru?";
      }

      // Anxiety, tension & stress
      if (lower.contains('tension') ||
          lower.contains('bayam') ||
          lower.contains('bhayam') ||
          lower.contains('stress') ||
          lower.contains('anxious') ||
          lower.contains('fear')) {
        return "Tension padakandi, nenu unnanu. Asalu em jarigindhi, deni gurinchi antha tension ga undhi?";
      }

      // Anger & frustration
      if (lower.contains('kopam') ||
          lower.contains('chiraaku') ||
          lower.contains('angry')) {
        return "Meeru antha kopamga undadam lo thappu ledu. Asalu em jarigindhi, evaru mimmalni hurt chesaru?";
      }

      // Loneliness
      if (lower.contains('ontari') ||
          lower.contains('ontarithanam') ||
          lower.contains('alone')) {
        return "Ontarithanam chala kastanga untundhi. Ee roju em jarigindhi meeku antha ontariga anipinchadaniki?";
      }

      // Joy & Happiness
      if (lower.contains('happy') ||
          lower.contains('santhosham') ||
          lower.contains('anandam') ||
          lower.contains('gelichanu') ||
          lower.contains('offer')) {
        return "Adi vinnanduku chala santhoshanga undhi! 🌸 Ee manchi vishayam gurinchi inka cheppalanipisthe cheppu.";
      }

      // Suggestions & solutions request
      if (lower.contains('suggestion') ||
          lower.contains('solve') ||
          lower.contains('em cheyali') ||
          lower.contains('solution') ||
          lower.contains('ela cheyali')) {
        return "Mundhu okasari deep breath theesukondi. Manam ee problem ni step by step solve chesukovachu. First, meeku unna tension lo mukhyamainadi emititi?";
      }

      // Follow-up after user already shared situation (ONLY if previous was venting struggle)
      if (history.isNotEmpty && _hasRecentUserDistress(history)) {
        return "Adi chala hurt chesi untundi. Ippudu meeku konchem suggestions kavala, leda nenu silent ga vintundala?";
      }

      // Greetings
      if (lower == 'hi' ||
          lower == 'hello' ||
          lower.contains('ela unnav') ||
          lower.contains('bagunnara')) {
        return "Hello! 🌿 Nenu mee Miora. Ela unnaru? Ee roju mee roju ela gadusthondi?";
      }

      // General statement in Romanized Telugu
      return "Nenu vintunnanu. Em jarigindo cheppandi, meeku toduga untanu.";
    }

    // 2. TELUGU SCRIPT (తెలుగు)
    if (lang == _UserLanguage.teluguScript) {
      if (lower.contains('బాధ') ||
          lower.contains('ఏడుపు') ||
          lower.contains('కష్టం')) {
        return "అయ్యో, ఏమి జరిగింది? ఎందుకు అంత బాధగా ఉంది? చెప్పాలనిపిస్తే చెప్పండి, నేను శ్రద్ధగా వింటాను.";
      }
      if (lower.contains('టెన్షన్') ||
          lower.contains('భయం') ||
          lower.contains('ఒత్తిడి')) {
        return "టెన్షన్ పడకండి, నేను ఉన్నాను. అసలు ఏమి జరిగింది, దేని గురించి అంత టెన్షన్ గా ఉంది?";
      }
      if (lower.contains('నమస్కారం') ||
          lower.contains('బాగున్నారా') ||
          lower.contains('హలో')) {
        return "నమస్కారం! 🌿 నేను మీ మియోరా. మీరు ఎలా ఉన్నారు, ఈరోజు మీ రోజు ఎలా గడుస్తోంది?";
      }
      return "నేను వింటున్నాను. ఏమి జరిగిందో నిరభ్యంతరంగా చెప్పండి, నేను మీకు తోడుగా ఉంటాను.";
    }

    // 3. SPANISH
    if (lang == _UserLanguage.spanish) {
      if (lower.contains('triste') ||
          lower.contains('llorar') ||
          lower.contains('dolor')) {
        return "Lamento mucho que te sientas así. ¿Pasó algo hoy que te hizo sentir triste? Te escucho.";
      }
      if (lower.contains('ansiedad') ||
          lower.contains('miedo') ||
          lower.contains('estrés')) {
        return "Respira hondo conmigo. ¿Qué es lo que más te está preocupando en este momento?";
      }
      if (lower.contains('hola') || lower.contains('buenos')) {
        return "¡Hola! 🌿 Estoy aquí contigo. ¿Cómo va tu día hoy?";
      }
      return "Te escucho con atención. Cuéntame con calma qué está pasando.";
    }

    // 4. HINDI (DEVANAGARI)
    if (lang == _UserLanguage.hindi) {
      if (lower.contains('दुख') ||
          lower.contains('उदास') ||
          lower.contains('रोना') ||
          lower.contains('दर्द')) {
        return "मुझे बहुत अफ़सोस है। क्या आज कुछ ऐसा हुआ जिससे आप उदास हैं? मैं यहीं हूँ, आप बता सकते हैं।";
      }
      if (lower.contains('चिंता') ||
          lower.contains('घबराहट') ||
          lower.contains('डर') ||
          lower.contains('तनाव')) {
        return "गहरी साँस लीजिए, मैं आपके साथ हूँ। किस बात को लेकर इतनी चिंता हो रही है?";
      }
      if (lower.contains('नमस्ते') ||
          lower.contains('हैलो') ||
          lower.contains('हाय')) {
        return "नमस्ते! 🌿 मैं यहीं आपके साथ हूँ। आज आपका दिन कैसा चल रहा है?";
      }
      return "मैं आपको ध्यान से सुन रहा हूँ। जो भी दिल में है, बेझिझक मुझसे साझा करें।";
    }

    // 5. HINGLISH (ROMANIZED HINDI)
    if (lang == _UserLanguage.hinglish) {
      if (lower.contains('sad') ||
          lower.contains('dukhi') ||
          lower.contains('dard') ||
          lower.contains('rona') ||
          lower.contains('bura lag')) {
        return "Mujhe sunkar bura laga. Aaj aisa kya hua jiski wajah se aap itna sad feel kar rahe hain? Main sun raha hoon.";
      }
      if (lower.contains('tension') ||
          lower.contains('pareshan') ||
          lower.contains('anxious') ||
          lower.contains('stress')) {
        return "Tension mat lijiye, relax kijiye. Aisa kya hua jo aapko itna pareshan kar raha hai?";
      }
      if (lower.contains('namaste') ||
          lower.contains('kaise ho') ||
          lower.contains('hello')) {
        return "Namaste! 🌿 Main yahan aapke saath hoon. Aaj aapka din kaisa ja raha hai?";
      }
      return "Main sun raha hoon. Dil khol kar batayein, main aapke saath hoon.";
    }

    // 6. TAMIL (SCRIPT)
    if (lang == _UserLanguage.tamil) {
      if (lower.contains('கவலை') ||
          lower.contains('சோகம்') ||
          lower.contains('அழுகை') ||
          lower.contains('வலி')) {
        return "அய்யோ, என்ன நடந்தது? இன்று என்ன உங்களை இவ்வளவு கவலைப்பட வைத்தது? சொல்லுங்கள், நான் கேட்கிறேன்.";
      }
      if (lower.contains('வணக்கம்') || lower.contains('ஹலோ')) {
        return "வணக்கம்! 🌿 நான் உங்களுடன் இருக்கிறேன். இன்று உங்கள் நாள் எப்படி இருக்கிறது?";
      }
      return "நான் கேட்கிறேன். உங்கள் மனதில் உள்ளதை தயங்காமல் என்னிடம் சொல்லுங்கள்.";
    }

    // 7. TANGLISH (ROMANIZED TAMIL)
    if (lang == _UserLanguage.tanglish) {
      if (lower.contains('sad') ||
          lower.contains('kavalai') ||
          lower.contains('kashtam') ||
          lower.contains('valikuthu')) {
        return "Kashtapadatheenga, naan unga kooda thaan irukken. Enna aachu, enna vishayam ungala hurt pannudhu?";
      }
      if (lower.contains('vanakkam') ||
          lower.contains('epdi irukinga') ||
          lower.contains('hello')) {
        return "Vanakkam! 🌿 Naan unga kooda thaan irukken. Innaiku day epdi pogudhu?";
      }
      return "Naan listen panren. Manasula irukkardha freely enkitta sollunga.";
    }

    // 8. FRENCH
    if (lang == _UserLanguage.french) {
      if (lower.contains('triste') || lower.contains('pleurer')) {
        return "Je suis désolé que tu te sentes ainsi. S'est-il passé quelque chose aujourd'hui ? Je t'écoute.";
      }
      return "Je t'écoute avec bienveillance. Dis-moi ce que tu as sur le cœur.";
    }

    // 9. GERMAN
    if (lang == _UserLanguage.german) {
      if (lower.contains('traurig') || lower.contains('weinen')) {
        return "Es tut mir leid, dass du dich so fühlst. Ist heute etwas Bestimmtes passiert? Ich höre dir zu.";
      }
      return "Ich höre dir gerne zu. Erzähl mir, was dich beschäftigt.";
    }

    // 10. ARABIC
    if (lang == _UserLanguage.arabic) {
      if (lower.contains('حزين') ||
          lower.contains('بكاء') ||
          lower.contains('ألم')) {
        return "أنا آسف جداً لأنك تشعر بالحزن. هل حدث شيء جعلك تشعر هكذا؟ أنا هنا أستمع إليك.";
      }
      return "أنا أستمع إليك باهتمام. لا تتردد في مشاركة ما في قلبك.";
    }

    return null;
  }

  // ===========================================================================
  // FACTUAL & KNOWLEDGE QUESTION ANSWERING
  // ===========================================================================

  String? _answerFactualOrKnowledgeQuestion({
    required String prompt,
    required String lower,
    required _UserLanguage activeLanguage,
    required List<ChatMessage> history,
  }) {
    // 1. Python programming
    if (lower.contains('what is python') ||
        lower.contains('explain python') ||
        lower == 'python' ||
        lower.contains('python language') ||
        lower.contains('python ante enti')) {
      if (activeLanguage == _UserLanguage.tenglish ||
          activeLanguage == _UserLanguage.telEnglishMixed) {
        return "Python anedhi oka chala popular high-level programming language. Deeni syntax simple ga undadam valla web development, data science, mariyu AI lo widely vadatharu.";
      }
      if (activeLanguage == _UserLanguage.teluguScript) {
        return "పైథాన్ అనేది ఒక ప్రముఖ హై-లెవల్ ప్రోగ్రామింగ్ భాష. దీని సులభమైన సింటాక్స్ వల్ల వెబ్ డెవలప్‌మెంట్, డేటా సైన్స్ మరియు ఆర్టిఫిషియల్ ఇంటెలిజెన్స్ (AI) లలో విస్తృతంగా ఉపయోగిస్తారు.";
      }
      return "Python is a popular, high-level, interpreted programming language known for its clear syntax and versatility. It is widely used in web development, data science, artificial intelligence, and automation.";
    }

    // 2. Machine Learning
    if (lower.contains('what is machine learning') ||
        lower.contains('explain machine learning') ||
        lower.contains('what is ml') ||
        lower.contains('machine learning ante enti') ||
        lower == 'machine learning') {
      if (activeLanguage == _UserLanguage.tenglish ||
          activeLanguage == _UserLanguage.telEnglishMixed) {
        return "Machine Learning anedhi AI lo oka branch. Deenilo computers data mariyu experience nunchi patterns nerchukuni predictions chesthayi, explicit coding avasaram lekunda.";
      }
      if (activeLanguage == _UserLanguage.teluguScript) {
        return "మెషిన్ లెర్నింగ్ అనేది కృత్రిమ మేధస్సు (AI) లో ఒక విభాగం. ఇందులో కంప్యూటర్లు డేటా మరియు అనుభవం ఆధారంగా స్వయంగా నేర్చుకుని నిర్ణయాలు తీసుకుంటాయి.";
      }
      return "Machine learning is a branch of artificial intelligence where computer systems learn patterns from data and past experience to make predictions or decisions, rather than following strictly hardcoded instructions.";
    }

    // 3. Interview preparation
    if (lower.contains('interview') &&
        (lower.contains('prepare') ||
            lower.contains('prep') ||
            lower.contains('how') ||
            lower.contains('crack') ||
            lower.contains('tips'))) {
      if (activeLanguage == _UserLanguage.tenglish ||
          activeLanguage == _UserLanguage.telEnglishMixed) {
        return "Interview ki prepare avvadaniki main steps:\n1. Company & job description baaga research cheyandi.\n2. Projects ni STAR method (Situation, Task, Action, Result) tho explain cheyandi.\n3. Core concepts revise cheyandi.\n4. Interviewer ni adagadaniki 2-3 manchi questions ready ga pettukondi.";
      }
      return "To prepare effectively for an interview:\n1. Research the company, role responsibilities, and team projects.\n2. Structure your work experiences using the STAR method (Situation, Task, Action, Result).\n3. Review core technical and problem-solving fundamentals.\n4. Prepare 2-3 thoughtful questions to ask the interviewer at the end.";
    }

    // 4. Flutter & Dart
    if (lower.contains('what is flutter') ||
        lower.contains('flutter ante enti')) {
      return "Flutter is an open-source UI software development kit created by Google. It enables developers to build natively compiled applications for mobile, web, and desktop from a single Dart codebase.";
    }
    if (lower.contains('what is dart')) {
      return "Dart is a client-optimized, object-oriented language developed by Google, designed for fast apps on any platform and primarily used with Flutter.";
    }

    // 5. Photosynthesis
    if (lower.contains('photosynthesis')) {
      return "Photosynthesis is how green plants turn sunlight, water, and CO₂ into oxygen and food using chlorophyll. Isn't nature amazing?";
    }

    // 6. Sky is blue
    if (lower.contains('why is the sky blue')) {
      return "The sky is blue because sunlight scatters through atmospheric gases, with blue light scattering most due to its short wavelengths!";
    }

    // 7. Artificial Intelligence
    if (lower.contains('what is ai') ||
        lower.contains('artificial intelligence')) {
      return "Artificial intelligence (AI) refers to computer systems engineered to simulate human intelligence, enabling learning, problem-solving, and language comprehension.";
    }

    // 8. Coding / Programming
    if (lower.contains('what is coding') ||
        lower.contains('what is programming')) {
      return "Coding is writing instructions in computer languages that tell machines and software what tasks to carry out.";
    }

    // 9. DNA & Gravity
    if (lower.contains('what is dna')) {
      return "DNA (deoxyribonucleic acid) is the genetic blueprint that contains the biological instructions for the development and functioning of living organisms.";
    }
    if (lower.contains('what is gravity')) {
      return "Gravity is the fundamental force of attraction between masses, keeping planets in orbit and objects grounded on Earth.";
    }

    // 10. General factual fallback when offline
    final isGeneralFactual =
        (lower.startsWith('what is ') ||
            lower.startsWith('who is ') ||
            lower.startsWith('where is ') ||
            lower.startsWith('when did ') ||
            lower.startsWith('explain ')) &&
        !lower.contains('anxious') &&
        !lower.contains('sad') &&
        !lower.contains('failure') &&
        !lower.contains('anger') &&
        !lower.contains('miora') &&
        !lower.contains('example');

    if (isGeneralFactual) {
      final topic = prompt
          .replaceAll(
            RegExp(
              r'^(what is|who is|where is|when did|explain)\s+',
              caseSensitive: false,
            ),
            '',
          )
          .replaceAll('?', '')
          .trim();
      if (topic.isNotEmpty &&
          topic.toLowerCase() != 'it' &&
          topic.toLowerCase() != 'this' &&
          topic.toLowerCase() != 'that') {
        if (activeLanguage == _UserLanguage.tenglish) {
          return "Naaku offline mode lo internet access lekapovadam valla $topic gurinchi poorthi details teliyavu. Settings lo Gemini API key add chesthe real-time lo answer cheyagalanu.";
        }
        return "As Miora's offline companion, I don't have internet access or verified information about '$topic'. If you'd like live answers, you can connect a free Gemini API key in Settings, or we can chat about how your day is going!";
      }
    }

    return null;
  }

  // ===========================================================================
  // ENGLISH SHORT, NATURAL & EMPATHETIC RESPONSES
  // ===========================================================================

  String? _handleConversationalContinuity(
    String lower,
    List<ChatMessage> history,
    String nameGreeting,
    int seed,
  ) {
    final isAffirmative =
        lower == 'yes' ||
        lower.startsWith('yes ') ||
        lower == 'yes please' ||
        lower == 'yeah' ||
        lower.startsWith('yeah ') ||
        lower == 'sure' ||
        lower.startsWith('sure ') ||
        lower == 'ok' ||
        lower == 'okay' ||
        lower == "i'd like that" ||
        lower == 'let\'s do it' ||
        lower == 'please';

    if (isAffirmative && history.isNotEmpty) {
      final lastMioraMsg = history.lastWhere(
        (m) => !m.isUser,
        orElse: () => ChatMessage.miora(text: ''),
      );
      final lastText = lastMioraMsg.text.toLowerCase();

      if (lastText.contains('breath') || lastText.contains('breathe')) {
        return "Let's take a slow breath together: gently inhale for 4 counts, then release smoothly. How does that feel?";
      }

      if (lastText.contains('grounding')) {
        return "Look around right now: name 3 colors you see and 1 object you can touch. What is right beside you?";
      }

      return "I'm listening with an open heart. What's the main thought on your mind?";
    }

    final isNegative =
        lower == 'no' ||
        lower == 'nope' ||
        lower == 'not really' ||
        lower == "i don't want to" ||
        lower == 'nothing';

    if (isNegative) {
      return "That's completely okay. Zero pressure. What feels most comfortable for you right now?";
    }

    if (lower == "i don't know" || lower == 'not sure' || lower == 'idk') {
      return "Not knowing is completely fine. If you didn't have to figure anything out right now, what do you need most?";
    }

    return null;
  }

  String _generateGreetingResponse(
    String nameGreeting,
    bool hasLoggedMood,
    String loggedMoodId,
    String loggedMoodNote,
    int seed,
  ) {
    if (hasLoggedMood && loggedMoodId.isNotEmpty) {
      return "Hello! 🌿 I noticed you checked in feeling anxious earlier today. Take a gentle breath—how are you holding up right now?";
    }

    final generalGreetings = [
      "Hello! 🌿 I'm right here with you. How are you feeling in this moment?",
      "Hi! 🌸 Welcome to your safe sanctuary. What is on your heart today?",
    ];
    return generalGreetings[seed % generalGreetings.length];
  }

  String? _detectEmotionalState(String lower) {
    if (lower.contains('feeling bad') ||
        lower.contains('feel bad') ||
        lower.contains('bad feeling') ||
        lower.contains('bad mood') ||
        lower.contains('feels bad') ||
        lower == 'bad' ||
        lower.startsWith('bad ') ||
        lower.contains('terrible') ||
        lower.contains('awful') ||
        lower.contains('not feeling good') ||
        lower.contains('not feeling well') ||
        lower == 'feeling bad') {
      return 'feeling_bad';
    }

    if (lower.contains('anxious') ||
        lower.contains('anxiety') ||
        lower.contains('panic') ||
        lower.contains('terrified') ||
        lower.contains('scared') ||
        lower.contains('fear') ||
        lower.contains('nervous') ||
        lower.contains('dread') ||
        lower.contains('overwhelm') ||
        lower.contains('stress') ||
        lower.contains('restless')) {
      return 'anxiety';
    }

    if (lower.contains('low feeling') ||
        lower.contains('feeling low') ||
        lower.contains('feel low') ||
        lower.contains('feels low') ||
        lower == 'low' ||
        (lower.contains('down') &&
            !lower.contains('calm down') &&
            !lower.contains('slow down') &&
            !lower.contains('settle down')) ||
        lower.contains('gloomy') ||
        lower.contains('blue')) {
      return 'feeling_low';
    }

    if (lower.contains('burnout') ||
        lower.contains('empty') ||
        lower.contains('numb') ||
        lower.contains('tired of everything') ||
        (lower.contains('drained') && lower.contains('exhausted'))) {
      return 'burnout';
    }

    if (lower.contains('fully tired') ||
        lower.contains('feeling tired') ||
        lower.contains('feel tired') ||
        lower.contains('so tired') ||
        lower.contains('exhausted') ||
        lower.contains('drained') ||
        lower.contains('fatigued') ||
        lower.contains('weary') ||
        lower.contains('no energy') ||
        lower.contains('sleepy') ||
        lower.contains('tired')) {
      return 'tiredness';
    }

    if (lower.contains('sad') ||
        lower.contains('sadness') ||
        lower.contains('crying') ||
        lower.contains('tears') ||
        lower.contains('heartbroken') ||
        lower.contains('hurts') ||
        lower.contains('grief') ||
        lower.contains('depressed') ||
        lower.contains('heavy heart')) {
      return 'sadness';
    }

    if (lower.contains('lonely') ||
        lower.contains('alone') ||
        lower.contains('isolated') ||
        lower.contains('nobody cares') ||
        lower.contains('disconnected')) {
      return 'loneliness';
    }

    if (lower.contains('angry') ||
        lower.contains('mad') ||
        lower.contains('furious') ||
        lower.contains('rage') ||
        lower.contains('annoyed') ||
        lower.contains('irritated') ||
        lower.contains('frustrated') ||
        lower.contains('unfair')) {
      return 'anger';
    }

    if (lower.contains('guilt') ||
        lower.contains('guilty') ||
        lower.contains('shame') ||
        lower.contains('my fault') ||
        lower.contains('regret')) {
      return 'guilt';
    }

    if (lower.contains('insecure') ||
        lower.contains('failure') ||
        lower.contains('feel like a failure') ||
        lower.contains('not good enough') ||
        lower.contains('worthless') ||
        lower.contains('self-doubt')) {
      return 'insecurity';
    }

    if (lower.contains('happy') ||
        lower.contains('excited') ||
        lower.contains('passed') ||
        lower.contains('won') ||
        lower.contains('celebrate') ||
        lower.contains('proud of') ||
        lower.contains('job offer')) {
      return 'happy';
    }

    if (lower.contains('peaceful') ||
        lower.contains('calm') ||
        lower.contains('relief') ||
        lower.contains('relieved')) {
      return 'calm';
    }

    return null;
  }

  bool _isQuestionPrompt(String lower, String prompt) {
    if (prompt.contains('?')) return true;
    final startWords = [
      'what',
      'how',
      'why',
      'where',
      'when',
      'who',
      'can',
      'could',
      'should',
      'is',
      'are',
      'do',
      'does',
    ];
    return startWords.any((w) => lower.startsWith('$w ') || lower == w);
  }

  bool _isGreeting(String lower) {
    final greetings = [
      'hi',
      'hello',
      'hey',
      'good morning',
      'good afternoon',
      'good evening',
      'hi miora',
      'hello miora',
    ];
    return greetings.any((g) => lower == g || lower.startsWith('$g '));
  }

  String? _answerEmotionQuestion({
    required String prompt,
    required String lower,
    required String emotion,
    required String nameGreeting,
    required int seed,
  }) {
    if (emotion == 'feeling_bad') {
      if (lower.contains('why')) {
        return "Days where everything just feels bad often happen when stress accumulates quietly under the surface. Did a specific event trigger this, or did it creep up slowly?";
      }
      return "I'm really sorry you're feeling bad right now. Did something happen today, or has it just been a heavy day overall?";
    }

    if (emotion == 'feeling_low') {
      if (lower.contains('why')) {
        return "Feeling low can come from emotional fatigue, burnout, or unexpressed worries. What has been on your mind the most today?";
      }
      return "Feeling low can feel so heavy and quiet. Has something in particular been weighing on you lately?";
    }

    if (emotion == 'tiredness') {
      if (lower.contains('why')) {
        return "Persistent tiredness is often your mind and body signaling that you're running on empty. Have you been able to get restful sleep, or is daily stress draining you?";
      }
      return "Sounds like your energy is really drained. Was it a physically long day, or is something emotionally wearing you out?";
    }

    if (emotion == 'anxiety') {
      if (lower.contains('why')) {
        return "Morning anxiety often happens when our nervous system wakes up with a surge of cortisol before our mind feels ready. What's the first worry that comes to mind when you wake up?";
      }
      return "Try a quick reset: take two deep breaths in through your nose, then a slow sigh out through your mouth. How does your body feel right now?";
    }

    if (emotion == 'sadness') {
      if (lower.contains('why')) {
        return "Sadness often surfaces from quiet emotional fatigue, subtle loss, or unmet needs. What feels like the heaviest part of it right now?";
      }
      return "When sadness feels heavy, let the tears flow without guilt and wrap yourself in warmth. Did something happen today that brought this on?";
    }

    if (emotion == 'anger') {
      return "Anger often acts as a protective boundary or guardian emotion when something feels deeply unfair. What tested your patience today?";
    }

    if (emotion == 'loneliness') {
      return "Loneliness often comes from craving real connection, not just being around people. Has something happened recently that made you feel disconnected?";
    }

    if (emotion == 'insecurity') {
      return "Feeling like a failure usually comes from perfectionist expectations rather than your real worth. What standard are you judging yourself by right now?";
    }

    return null;
  }

  String? _matchDomainKnowledge(String lower, String nameGreeting, int seed) {
    if (lower.contains('sleep') ||
        lower.contains('insomnia') ||
        lower.contains("can't sleep")) {
      return "Try dimming all screens 30 minutes before bed and using the 4-7-8 breathing method to quiet your mind. Are racing thoughts keeping you awake tonight?";
    }

    if (lower.contains('study') ||
        lower.contains('exam') ||
        lower.contains('focus') ||
        lower.contains('procrastinat')) {
      return "Try starting with just 2 minutes using the 25/5 Pomodoro rhythm to lower friction. What is the first small task you want to tackle?";
    }

    if (lower.contains('ignoring me') ||
        lower.contains('ignored me') ||
        (lower.contains('friend') && lower.contains('fight'))) {
      return "That really hurts, especially when you care about them. Did something specific happen between you, or did the distance start suddenly?";
    }

    if (lower.contains('who are you') || lower.contains('what is miora')) {
      return "I'm Miora, your private companion here to listen, support your reflections, and help you find calm.";
    }

    return null;
  }

  String _generateEmotionVentingResponse({
    required String emotion,
    required String prompt,
    required String lower,
    required int seed,
    required List<ChatMessage> history,
  }) {
    if (emotion == 'feeling_bad') {
      return "I'm really sorry you're feeling bad today. Did something happen to bring this on, or has it just been a heavy day?";
    }

    if (emotion == 'feeling_low') {
      return "Feeling low can feel so heavy and quiet. Has something in particular been weighing on you lately?";
    }

    if (emotion == 'tiredness') {
      return "Sounds like your energy is really drained. Was it a physically long day, or is something emotionally wearing you out?";
    }

    if (emotion == 'loneliness') {
      return "That sounds really difficult. Has something happened today that's making you feel lonely?";
    }

    if (emotion == 'anxiety') {
      return "Take a gentle breath—you don't have to carry all of this at once. What part of work is feeling most overwhelming right now?";
    }

    if (emotion == 'sadness') {
      return "I'm really sorry you're carrying that heavy feeling today. Did something happen, or has this been building up for a while?";
    }

    if (emotion == 'anger') {
      return "It's completely understandable to feel angry when things feel unfair. What happened that triggered this anger?";
    }

    if (emotion == 'guilt') {
      return "Guilt can feel so heavy, but remember that you're human and deserve compassion too. What's weighing on your conscience the most?";
    }

    if (emotion == 'burnout') {
      return "Burnout is your body's shield asking for real rest. When was the last time you gave your battery a chance to recharge?";
    }

    if (emotion == 'insecurity') {
      return "Feeling inadequate or like a failure can be so painful, but your worth isn't defined by one moment. What standard are you holding yourself to right now?";
    }

    if (emotion == 'happy') {
      return "That brings such a joyful smile to my heart! You should be so proud of yourself—what was the best part of getting the news?";
    }

    if (emotion == 'calm') {
      return "I feel that peace with you 🌿 Take a slow breath and enjoy this gentle moment.";
    }

    final generalSupport = [
      "I'm right here beside you. Would you like to tell me more about what's going on?",
      "Thank you for sharing that with me. What's been the hardest part of this for you?",
      "Take your time. I'm here whenever you're ready to say more about how you're feeling.",
    ];
    return generalSupport[seed % generalSupport.length];
  }

  String _synthesizeNaturalQuestionAnswer({
    required String prompt,
    required String lower,
    required int seed,
  }) {
    if (lower.startsWith('why')) {
      return "Questions like that often surface when we're trying to make sense of our feelings or stress. What brought this thought to your mind today?";
    }

    if (lower.startsWith('how') || lower.contains('how to')) {
      return "When working through something like this, taking one small, clear step is usually best. What would feel like the most helpful first step for you?";
    }

    return "That's a thoughtful question. What part of this feels most important for you right now?";
  }

  String _synthesizeNaturalStatementResponse({
    required String prompt,
    required String lower,
    required int seed,
    required List<ChatMessage> history,
  }) {
    if (lower.startsWith('i ') ||
        lower.startsWith("i'm ") ||
        lower.startsWith('my ')) {
      final personalReflections = [
        "Thank you for sharing that with me. Did something specific happen today that brought this to mind?",
        "I hear you. How has that been affecting how you feel throughout your day?",
        "It takes honesty to put that into words. What part of that feels most present for you right now?",
      ];
      return personalReflections[seed % personalReflections.length];
    }

    final generalReflections = [
      "I'm listening closely. How has that been sitting with you today?",
      "Thank you for opening up to me. What thought feels most prominent right now?",
      "I'm right here with you. Would you like to share a bit more about what that means for you?",
    ];
    return generalReflections[seed % generalReflections.length];
  }

  static bool _hasRecentUserDistress(List<ChatMessage> history) {
    for (int i = history.length - 1; i >= 0; i--) {
      final msg = history[i];
      if (msg.isUser) {
        final text = msg.text.toLowerCase();
        if (text.contains('sad') ||
            text.contains('badha') ||
            text.contains('bad') ||
            text.contains('low') ||
            text.contains('tired') ||
            text.contains('exhausted') ||
            text.contains('hurt') ||
            text.contains('tension') ||
            text.contains('problem') ||
            text.contains('stress') ||
            text.contains('fight') ||
            text.contains('crying') ||
            text.contains('angry') ||
            text.contains('lonely')) {
          return true;
        }
      }
    }
    return false;
  }

  // ===========================================================================
  // JOKES, STORIES, QUOTES
  // ===========================================================================

  String _getRandomJoke(int seed) {
    final jokes = [
      "😄 Why don't scientists trust atoms? Because they make up everything!",
      "😄 What did one wall say to the other wall? 'I'll meet you at the corner!'",
      "😄 Why did the scarecrow win an award? Because he was outstanding in his field!",
      "😄 How do you organize a space party? You planet!",
      "😄 What do you call a fake noodle? An impasta!",
      "😄 Why did the bicycle fall over? Because it was two-tired!",
    ];
    return jokes[seed % jokes.length];
  }

  String _getRandomStory(int seed, String userName) {
    final stories = [
      "📖 **The Quiet Star**: High in the night sky, a tiny star felt too small among the giant constellations. But a lost traveler looked up and whispered, *'Thank goodness for that gentle star—it guides my exact step.'* You don't need to light up the whole world; just being yourself is enough to guide someone home.",
      "📖 **The Cracked Vase**: A water bearer carried a cracked pot that leaked along the walk. Ashamed, the pot apologized. The bearer smiled: *'Notice the wildflowers that only bloomed on your side of the path? Your uniqueness watered seeds that made the whole road beautiful.'*",
    ];
    return stories[seed % stories.length];
  }

  String _getRandomQuote(int seed) {
    final quotes = [
      "✨ *'You have power over your mind - not outside events. Realize this, and you will find strength.'* — Marcus Aurelius",
      "✨ *'Smile, breathe, and go slowly.'* — Thich Nhat Hanh",
      "✨ *'Almost everything will work again if you unplug it for a few minutes, including you.'* — Anne Lamott",
      "✨ *'Peace comes from within. Do not seek it without.'* — Buddha",
    ];
    return quotes[seed % quotes.length];
  }

  String _getRandomRiddle(int seed) {
    final riddles = [
      "🧩 What gets wetter the more it dries? *(Answer: A towel!)*",
      "🧩 I speak without a mouth and hear without ears. What am I? *(Answer: An echo!)*",
      "🧩 What has keys but no locks, space but no room? *(Answer: A keyboard!)*",
    ];
    return riddles[seed % riddles.length];
  }

  String _getRandomFact(int seed) {
    final facts = [
      "🌿 Trees communicate underground through fungal networks, sharing nutrients and warning each other about pests!",
      "🌊 Sea otters hold hands while sleeping so they don't drift away in ocean currents.",
      "🧠 Taking just 3 slow, deep breaths stimulates your vagus nerve and signals to your body that it is safe.",
    ];
    return facts[seed % facts.length];
  }

  String _getRandomJournalPrompt(int seed) {
    final prompts = [
      "✍️ *What is one small thing that brought comfort or a smile to your heart today?*",
      "✍️ *What is an expectation you are holding onto that you could give yourself permission to let go of?*",
      "✍️ *Describe a place where you felt completely safe and at ease. What did it feel like?*",
    ];
    return prompts[seed % prompts.length];
  }

  String _getBoredomIdeas() {
    return "Here are 3 quick ideas to refresh your day:\n"
        "1. 🍵 Brew a warm tea and focus only on the aroma for 3 minutes.\n"
        "2. 🚶 Take a 5-minute micro-walk outside without your phone.\n"
        "3. 📝 Open your Miora diary and free-write whatever random thoughts pop up.";
  }
}

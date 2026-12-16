import 'package:flutter_test/flutter_test.dart';
import 'package:miora/models/chat_conversation.dart';
import 'package:miora/models/chat_message.dart';
import 'package:miora/models/mood_entry.dart';
import 'package:miora/models/user_profile.dart';
import 'package:miora/services/ai_service.dart';
import 'package:miora/services/chat_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Phase 4: ChatMessage & ChatConversation Model Tests', () {
    test('1. ChatMessage serialization and deserialization', () {
      final userMsg = ChatMessage.user(text: 'I had a quiet day');
      final json = userMsg.toJson();
      final deserialized = ChatMessage.fromJson(json);

      expect(deserialized.id, equals(userMsg.id));
      expect(deserialized.text, equals('I had a quiet day'));
      expect(deserialized.isUser, isTrue);
      expect(deserialized.isMiora, isFalse);
      expect(deserialized.status, equals(MessageStatus.sent));
    });

    test('2. ChatReflection and ChatConversation serialization', () {
      final reflection = ChatReflection(
        id: 'refl-1',
        conversationId: 'convo-1',
        timestamp: DateTime(2026, 10, 6, 20, 0),
        moodAfter: 'calm',
        whatHelped: 'Breathing exercise',
        toRemember: 'Take one moment at a time',
        note: 'Felt lighter after chat',
      );

      final convo = ChatConversation(
        id: 'convo-1',
        title: 'Evening Reflection',
        createdAt: DateTime(2026, 10, 6, 19, 30),
        updatedAt: DateTime(2026, 10, 6, 20, 0),
        messages: [
          ChatMessage.user(text: 'Hello Miora'),
          ChatMessage.miora(text: 'Hello friend'),
        ],
        reflection: reflection,
      );

      final json = convo.toJson();
      final fromJson = ChatConversation.fromJson(json);

      expect(fromJson.id, equals('convo-1'));
      expect(fromJson.title, equals('Evening Reflection'));
      expect(fromJson.messages.length, equals(2));
      expect(fromJson.reflection, isNotNull);
      expect(fromJson.reflection?.moodAfter, equals('calm'));
      expect(fromJson.reflection?.whatHelped, equals('Breathing exercise'));
    });
  });

  group('Phase 4: LocalAiService & Safety Guardrail Tests', () {
    final aiService = LocalAiService();

    test('3. Crisis distress prompt detection and safety response', () async {
      expect(aiService.isDistressPrompt('I want to die'), isTrue);
      expect(aiService.isDistressPrompt('thinking of suicide'), isTrue);
      expect(aiService.isDistressPrompt('I am feeling happy today'), isFalse);

      final safetyResponse = await aiService.generateResponse(
        prompt: 'I feel like giving up on life, I want to die',
        history: [],
      );

      // Verify crisis numbers and non-clinical empathetic tone
      expect(safetyResponse, contains('988'));
      expect(safetyResponse, contains('741741'));
      expect(safetyResponse, contains('Trusted People'));
      expect(safetyResponse, isNot(contains('I am your only friend')));
    });

    test(
      '4. Emotion-aware supportive responses (Anxiety, Sadness, Grounding)',
      () async {
        final anxiousResponse = await aiService.generateResponse(
          prompt: "I'm feeling so anxious and overwhelmed with work",
          history: [],
        );
        expect(anxiousResponse, contains('breath'));

        final groundingResponse = await aiService.generateResponse(
          prompt: 'Please share a grounding exercise with me',
          history: [],
        );
        expect(groundingResponse, contains('slow breath'));

        final sadResponse = await aiService.generateResponse(
          prompt: 'I feel very sad and lonely today',
          history: [],
        );
        expect(sadResponse, contains('heavy'));

        final friendConflictResponse = await aiService.generateResponse(
          prompt: 'My friends have been ignoring me all week',
          history: [],
        );
        expect(friendConflictResponse, contains('hurt'));
      },
    );

    test('5. AI Personalization respects user consent', () async {
      final profileWithConsent = UserProfile(
        name: 'Aria',
        hobbies: ['Painting', 'Nature Walks'],
        createdAt: DateTime.now(),
        aiPersonalizationConsent: true,
      );

      final personalizedResponse = await aiService.generateResponse(
        prompt: 'Can we talk about Painting?',
        history: [],
        userProfile: profileWithConsent,
      );
      expect(personalizedResponse, contains('Painting'));

      final profileWithoutConsent = UserProfile(
        name: 'Aria',
        hobbies: ['Painting'],
        createdAt: DateTime.now(),
        aiPersonalizationConsent: false,
      );

      final nonPersonalizedResponse = await aiService.generateResponse(
        prompt: 'I need to reflect on today',
        history: [],
        userProfile: profileWithoutConsent,
      );
      expect(nonPersonalizedResponse, isNot(contains('Aria')));
    });
  });

  group('Phase 4: ChatService Persistence Tests', () {
    test('6. Save, retrieve active messages and clear chat', () async {
      final chatService = await ChatService.init();

      expect(await chatService.getActiveMessages(), isEmpty);

      final msg1 = ChatMessage.user(text: 'Checking in');
      final msg2 = ChatMessage.miora(text: 'Welcome to your safe sanctuary');

      await chatService.saveActiveMessage(msg1);
      await chatService.saveActiveMessage(msg2);

      final active = await chatService.getActiveMessages();
      expect(active.length, equals(2));
      expect(active[0].text, equals('Checking in'));
      expect(active[1].text, equals('Welcome to your safe sanctuary'));

      await chatService.clearActiveMessages();
      expect(await chatService.getActiveMessages(), isEmpty);
    });

    test('7. Archive conversation and save reflection', () async {
      final chatService = await ChatService.init();

      final msg1 = ChatMessage.user(text: 'Reflecting on my week');
      final msg2 = ChatMessage.miora(text: 'How did it feel overall?');
      await chatService.saveActiveMessage(msg1);
      await chatService.saveActiveMessage(msg2);

      final reflection = ChatReflection(
        id: 'refl-test',
        conversationId: 'convo-test',
        timestamp: DateTime.now(),
        moodAfter: 'happy',
        whatHelped: 'Talking things through',
      );

      final convo = await chatService.archiveActiveConversation(
        title: 'Weekly Check-in',
        reflection: reflection,
      );

      expect(convo, isNotNull);
      expect(await chatService.getActiveMessages(), isEmpty);

      final savedList = await chatService.getSavedConversations();
      expect(savedList.length, equals(1));
      expect(savedList.first.title, equals('Weekly Check-in'));

      final reflections = await chatService.getReflections();
      expect(reflections.length, equals(1));
      expect(reflections.first.moodAfter, equals('happy'));

      await chatService.deleteConversation(savedList.first.id);
      expect(await chatService.getSavedConversations(), isEmpty);
    });
  });

  group(
    'Phase 4: Emotional Attunement & Question-Answering Rectification Tests',
    () {
      final aiService = LocalAiService();

      test('8. Different questions produce tailored, distinct answers (No boilerplate repetition)', () async {
        final question1 = await aiService.generateResponse(
          prompt: 'Why do I feel so anxious in the morning?',
          history: [],
        );
        final question2 = await aiService.generateResponse(
          prompt: 'How can I fall asleep faster when my mind is racing?',
          history: [],
        );
        final question3 = await aiService.generateResponse(
          prompt: 'What is photosynthesis?',
          history: [],
        );
        final question4 = await aiService.generateResponse(
          prompt: 'Why do I feel like a failure?',
          history: [],
        );

        // Verify that responses are distinct and tailored to the respective questions
        expect(question1, isNot(equals(question2)));
        expect(question2, isNot(equals(question3)));
        expect(question3, isNot(equals(question4)));
        expect(question1, isNot(equals(question4)));

        // Verify question-specific content
        expect(
          question1.toLowerCase(),
          anyOf(
            contains('anxiety'),
            contains('nervous system'),
            contains('alarm'),
          ),
        );
        expect(
          question2.toLowerCase(),
          anyOf(contains('sleep'), contains('dim'), contains('4-7-8')),
        );
        expect(
          question3.toLowerCase(),
          anyOf(
            contains('photosynthesis'),
            contains('chlorophyll'),
            contains('plants'),
          ),
        );
        expect(
          question4.toLowerCase(),
          anyOf(contains('failure'), contains('worth'), contains('perfection')),
        );
      });

      test(
        '9. Emotion-specific question answering (Why, How to, Is it normal)',
        () async {
          // Why question about sadness
          final whySad = await aiService.generateResponse(
            prompt: 'Why do I feel sad for no reason?',
            history: [],
          );
          expect(
            whySad.toLowerCase(),
            anyOf(contains('sadness'), contains('loss'), contains('emotional')),
          );

          // How-to question about calming down
          final howCalm = await aiService.generateResponse(
            prompt: 'How to calm down when feeling panicked?',
            history: [],
          );
          expect(
            howCalm.toLowerCase(),
            anyOf(contains('sigh'), contains('reset'), contains('breath')),
          );

          // Is it normal question about anger
          final isNormalAnger = await aiService.generateResponse(
            prompt: 'Why do I get angry so quickly?',
            history: [],
          );
          expect(
            isNormalAnger.toLowerCase(),
            anyOf(
              contains('anger'),
              contains('boundary'),
              contains('guardian'),
            ),
          );
        },
      );

      test(
        '10. Attunement to user feelings (Guilt, Burnout, Loneliness, Joy)',
        () async {
          // Guilt
          final guiltResponse = await aiService.generateResponse(
            prompt: 'I feel so guilty about what happened yesterday',
            history: [],
          );
          expect(
            guiltResponse.toLowerCase(),
            anyOf(contains('guilt'), contains('human'), contains('compassion')),
          );

          // Burnout & Exhaustion
          final burnoutResponse = await aiService.generateResponse(
            prompt: 'I feel completely drained, exhausted and empty',
            history: [],
          );
          expect(
            burnoutResponse.toLowerCase(),
            anyOf(
              contains('burnout'),
              contains('rest'),
              contains('battery'),
              contains('shield'),
            ),
          );

          // Happiness & Win
          final happyResponse = await aiService.generateResponse(
            prompt: 'I got the job offer today, I am so excited!',
            history: [],
          );
          expect(
            happyResponse.toLowerCase(),
            anyOf(
              contains('joyful'),
              contains('smile'),
              contains('proud'),
              contains('celebrat'),
            ),
          );
        },
      );

      test('11. Integration with user logged mood context', () async {
        final todayMood = MoodEntry(
          id: 'mood-today',
          timestamp: DateTime.now(),
          moodId: 'anxious',
          note: 'Big presentation',
          tags: ['work', 'stress'],
        );

        final greetingWithMood = await aiService.generateResponse(
          prompt: 'Hello Miora',
          history: [],
          currentMood: todayMood,
        );

        expect(greetingWithMood.toLowerCase(), contains('anxious'));
      });

      test('12. Conversational continuity based on history', () async {
        final breathingOffer = ChatMessage.miora(
          text: 'Would you like to do a gentle breathing exercise with me?',
        );

        final yesResponse = await aiService.generateResponse(
          prompt: 'Yes please',
          history: [breathingOffer],
        );

        expect(
          yesResponse.toLowerCase(),
          anyOf(contains('breath'), contains('inhale'), contains('release')),
        );
      });

      test('13. Multilingual communication matches user language (Hindi, Hinglish, Tamil, Tanglish, Spanish)', () async {
        // Hindi
        final hindiRes = await aiService.generateResponse(
          prompt: 'नमस्ते, मुझे बहुत दुख हो रहा है',
          history: [],
        );
        expect(RegExp(r'[\u0900-\u097F]').hasMatch(hindiRes), isTrue);

        // Tamil
        final tamilRes = await aiService.generateResponse(
          prompt: 'வணக்கம், எனக்கு ரொம்ப கவலையா இருக்கு',
          history: [],
        );
        expect(RegExp(r'[\u0B80-\u0BFF]').hasMatch(tamilRes), isTrue);

        // Hinglish
        final hinglishRes = await aiService.generateResponse(
          prompt: 'main bohot sad hoon aaj',
          history: [],
        );
        expect(
          hinglishRes.toLowerCase(),
          anyOf(contains('saath'), contains('akela'), contains('bura')),
        );

        // Tanglish
        final tanglishRes = await aiService.generateResponse(
          prompt: 'romba kashtama irukku',
          history: [],
        );
        expect(
          tanglishRes.toLowerCase(),
          anyOf(
            contains('kavalapadatheenga'),
            contains('kooda'),
            contains('unga'),
          ),
        );

        // Spanish
        final spanishRes = await aiService.generateResponse(
          prompt: 'hola, estoy muy triste hoy',
          history: [],
        );
        expect(
          spanishRes.toLowerCase(),
          anyOf(contains('sientas'), contains('solo'), contains('lamento')),
        );
      });

      test('14. Simple, concise responses without long multi-paragraph walls of text', () async {
        final res = await aiService.generateResponse(
          prompt: 'I feel sad today',
          history: [],
        );
        expect(res.split('\n\n').length, lessThanOrEqualTo(2));
        expect(res.split(' ').length, lessThan(45));
      });

      test('15. Romanized Telugu (Tenglish) and Telugu script emotional responsiveness', () async {
        final teluguSadRes = await aiService.generateResponse(
          prompt: 'badha gaa vundhi edupu vasthundhi',
          history: [],
        );
        expect(
          teluguSadRes.toLowerCase(),
          anyOf(
            contains('avuna'),
            contains('enduku'),
            contains('suggestion'),
            contains('solve'),
          ),
        );

        final teluguRequest = await aiService.generateResponse(
          prompt: 'can you talk in telugu',
          history: [],
        );
        expect(
          teluguRequest.toLowerCase(),
          anyOf(contains('telugu'), contains('avunu'), contains('matlad')),
        );

        final teluguScriptRes = await aiService.generateResponse(
          prompt: 'బాధగా ఉంది ఏడుపు వస్తుంది',
          history: [],
        );
        expect(RegExp(r'[\u0C00-\u0C7F]').hasMatch(teluguScriptRes), isTrue);
      });

      test('16. Required exact user test cases for language matching and emotional flow', () async {
        // Case 1: "badha gaa undhi edupu vasthundhi"
        final case1 = await aiService.generateResponse(
          prompt: 'badha gaa undhi edupu vasthundhi',
          history: [],
        );
        expect(
          case1.toLowerCase(),
          anyOf(contains('ayyo'), contains('badhaga'), contains('vintanu')),
        );
        expect(case1, isNot(contains('**')));
        expect(case1, isNot(contains('Regarding')));

        // Case 2: "can you talk in telugu"
        final case2 = await aiService.generateResponse(
          prompt: 'can you talk in telugu',
          history: [],
        );
        expect(
          case2.toLowerCase(),
          anyOf(contains('avunu'), contains('telugu lo'), contains('maatlad')),
        );
        expect(case2, isNot(contains('Regarding')));
        expect(case2, isNot(contains('**you talk telugu**')));

        // Case 3: "naku chala tension ga undhi"
        final case3 = await aiService.generateResponse(
          prompt: 'naku chala tension ga undhi',
          history: [],
        );
        expect(
          case3.toLowerCase(),
          anyOf(
            contains('tension padakandi'),
            contains('unnanu'),
            contains('jarigindhi'),
          ),
        );
        expect(case3, isNot(contains('**')));

        // Case 4: "I feel sad today"
        final case4 = await aiService.generateResponse(
          prompt: 'I feel sad today',
          history: [],
        );
        expect(
          case4.toLowerCase(),
          anyOf(
            contains('heavy'),
            contains('sorry'),
            contains('did something happen'),
          ),
        );
        expect(case4, isNot(startsWith('I hear you')));
        expect(case4, isNot(contains('**')));

        // Case 5: "Naku English lo cheppu"
        final case5 = await aiService.generateResponse(
          prompt: 'Naku English lo cheppu',
          history: [
            ChatMessage.user(text: 'badha gaa undhi edupu vasthundhi'),
            ChatMessage.miora(
              text: 'Ayyo, em ayindhi? Enduku antha badhaga undhi?',
            ),
          ],
        );
        expect(
          case5.toLowerCase(),
          anyOf(
            contains('english'),
            contains('sure, i can speak'),
            contains('mind'),
          ),
        );

        // Case 6: "Estoy triste"
        final case6 = await aiService.generateResponse(
          prompt: 'Estoy triste',
          history: [],
        );
        expect(
          case6.toLowerCase(),
          anyOf(contains('sientas'), contains('triste'), contains('escucho')),
        );
      });

      test('17. User required exact examples (naku badha ga undhi, What is Python, can you talk in telugu, memory check)', () async {
        // User: "naku badha ga undhi"
        final badhaRes = await aiService.generateResponse(
          prompt: 'naku badha ga undhi',
          history: [],
        );
        expect(badhaRes.toLowerCase(), contains('ayyo'));
        expect(badhaRes.toLowerCase(), contains('cheppalanipisthe'));
        expect(badhaRes.toLowerCase(), contains('vintanu'));

        // User: "What is Python?"
        final pythonRes = await aiService.generateResponse(
          prompt: 'What is Python?',
          history: [],
        );
        expect(pythonRes.toLowerCase(), contains('python'));
        expect(pythonRes.toLowerCase(), contains('programming language'));
        expect(
          pythonRes.toLowerCase(),
          anyOf(contains('syntax'), contains('development'), contains('ai')),
        );

        // User: "can you talk in telugu"
        final teluguRes = await aiService.generateResponse(
          prompt: 'can you talk in telugu',
          history: [],
        );
        expect(teluguRes.toLowerCase(), contains('avunu'));
        expect(
          teluguRes.toLowerCase(),
          anyOf(contains('telugu lone'), contains('telugu lo')),
        );
        expect(teluguRes.toLowerCase(), contains('maatlad'));

        // User: "ninna cheppina problem gurthunda?" (without prior history)
        final memoryNoHistory = await aiService.generateResponse(
          prompt: 'ninna cheppina problem gurthunda?',
          history: [],
        );
        expect(
          memoryNoHistory.toLowerCase(),
          anyOf(
            contains('gurthuledu'),
            contains('memory'),
            contains('active chat'),
          ),
        );
        expect(memoryNoHistory.toLowerCase(), contains('vintanu'));

        // User: "ninna cheppina problem gurthunda?" (with prior history)
        final memoryWithHistory = await aiService.generateResponse(
          prompt: 'ninna cheppina problem gurthunda?',
          history: [
            ChatMessage.user(
              text: 'office lo chala tension ga undhi manager tho problem',
            ),
            ChatMessage.miora(
              text: 'Tension padakandi, nenu unnanu. Asalu em jarigindhi?',
            ),
          ],
        );
        expect(memoryWithHistory.toLowerCase(), contains('avunu'));
        expect(
          memoryWithHistory.toLowerCase(),
          anyOf(contains('mundhu'), contains('cheppavu')),
        );
      });

      test('18. Dynamic automatic language switching across turns', () async {
        // Turn 1: Romanized Telugu
        final t1 = await aiService.generateResponse(
          prompt: 'naku chala tension ga undhi',
          history: [],
        );
        expect(t1.toLowerCase(), contains('tension padakandi'));

        // Turn 2: User switches to English factual question
        final t2 = await aiService.generateResponse(
          prompt: 'What is Python?',
          history: [
            ChatMessage.user(text: 'naku chala tension ga undhi'),
            ChatMessage.miora(text: t1),
          ],
        );
        expect(t2.toLowerCase(), contains('programming language'));

        // Turn 3: User switches to Telugu script
        final t3 = await aiService.generateResponse(
          prompt: 'బాధగా ఉంది ఏడుపు వస్తుంది',
          history: [
            ChatMessage.user(text: 'What is Python?'),
            ChatMessage.miora(text: t2),
          ],
        );
        expect(RegExp(r'[\u0C00-\u0C7F]').hasMatch(t3), isTrue);

        // Turn 4: User switches back to Romanized Telugu
        final t4 = await aiService.generateResponse(
          prompt: 'can you talk in telugu',
          history: [
            ChatMessage.user(text: 'బాధగా ఉంది ఏడుపు వస్తుంది'),
            ChatMessage.miora(text: t3),
          ],
        );
        expect(t4.toLowerCase(), contains('avunu'));
        expect(t4.toLowerCase(), contains('telugu'));
      });

      test(
        '19. Factual honesty without pretending to have live internet access',
        () async {
          final unknownTopic = await aiService.generateResponse(
            prompt: 'What is the exact population of Reykjavik in 2026?',
            history: [],
          );
          expect(
            unknownTopic.toLowerCase(),
            anyOf(
              contains('offline'),
              contains('internet access'),
              contains('gemini api key'),
            ),
          );
        },
      );
    },
  );

  group('Comprehensive 8-Turn Multi-Turn Flow & Domain Intelligence Tests', () {
    final aiService = LocalAiService();

    test('20. Consecutive 8-turn conversation flow with context retention and multilingual switching', () async {
      final List<ChatMessage> history = [];

      // Turn 1: "FEELING BAD"
      final t1Prompt = 'FEELING BAD';
      final t1Response = await aiService.generateResponse(
        prompt: t1Prompt,
        history: history,
      );
      history.add(ChatMessage.user(text: t1Prompt));
      history.add(ChatMessage.miora(text: t1Response));

      expect(
        t1Response,
        isNot(contains("How has that been sitting with you today?")),
      );
      expect(t1Response.toLowerCase(), contains('bad'));
      expect(t1Response, contains('?')); // Ends with one gentle question

      // Turn 2: "low feeling"
      final t2Prompt = 'low feeling';
      final t2Response = await aiService.generateResponse(
        prompt: t2Prompt,
        history: history,
      );
      history.add(ChatMessage.user(text: t2Prompt));
      history.add(ChatMessage.miora(text: t2Response));

      expect(t2Response, isNot(equals(t1Response)));
      expect(
        t2Response,
        isNot(contains("How has that been sitting with you today?")),
      );
      expect(t2Response.toLowerCase(), contains('low'));
      expect(t2Response, contains('?'));

      // Turn 3: "fully tired"
      final t3Prompt = 'fully tired';
      final t3Response = await aiService.generateResponse(
        prompt: t3Prompt,
        history: history,
      );
      history.add(ChatMessage.user(text: t3Prompt));
      history.add(ChatMessage.miora(text: t3Response));

      expect(t3Response, isNot(equals(t1Response)));
      expect(t3Response, isNot(equals(t2Response)));
      expect(
        t3Response,
        isNot(contains("How has that been sitting with you today?")),
      );
      expect(
        t3Response.toLowerCase(),
        anyOf(contains('tired'), contains('energy'), contains('drained')),
      );
      expect(t3Response, contains('?'));

      // Turn 4: "What is Python?"
      final t4Prompt = 'What is Python?';
      final t4Response = await aiService.generateResponse(
        prompt: t4Prompt,
        history: history,
      );
      history.add(ChatMessage.user(text: t4Prompt));
      history.add(ChatMessage.miora(text: t4Response));

      expect(t4Response.toLowerCase(), contains('python'));
      expect(t4Response.toLowerCase(), contains('programming language'));

      // Turn 5: "Explain it with an example." (Follow-up referring to Python)
      final t5Prompt = 'Explain it with an example.';
      final t5Response = await aiService.generateResponse(
        prompt: t5Prompt,
        history: history,
      );
      history.add(ChatMessage.user(text: t5Prompt));
      history.add(ChatMessage.miora(text: t5Response));

      expect(t5Response.toLowerCase(), contains('python'));
      expect(t5Response, anyOf(contains('print('), contains('```python')));

      // Turn 6: "Naku chala tension ga undhi" (Romanized Telugu)
      final t6Prompt = 'Naku chala tension ga undhi';
      final t6Response = await aiService.generateResponse(
        prompt: t6Prompt,
        history: history,
      );
      history.add(ChatMessage.user(text: t6Prompt));
      history.add(ChatMessage.miora(text: t6Response));

      expect(
        t6Response.toLowerCase(),
        anyOf(
          contains('tension padakandi'),
          contains('undhi'),
          contains('nenu unnanu'),
        ),
      );

      // Turn 7: "నాకు బాధగా ఉంది" (Telugu script)
      final t7Prompt = 'నాకు బాధగా ఉంది';
      final t7Response = await aiService.generateResponse(
        prompt: t7Prompt,
        history: history,
      );
      history.add(ChatMessage.user(text: t7Prompt));
      history.add(ChatMessage.miora(text: t7Response));

      expect(RegExp(r'[\u0C00-\u0C7F]').hasMatch(t7Response), isTrue);
      expect(t7Response, anyOf(contains('బాధ'), contains('జరిగింది')));

      // Turn 8: "I want to talk in English now." (Explicit language switch back to English)
      final t8Prompt = 'I want to talk in English now.';
      final t8Response = await aiService.generateResponse(
        prompt: t8Prompt,
        history: history,
      );
      history.add(ChatMessage.user(text: t8Prompt));
      history.add(ChatMessage.miora(text: t8Response));

      expect(t8Response.toLowerCase(), contains('english'));
      expect(RegExp(r'[\u0C00-\u0C7F]').hasMatch(t8Response), isFalse);
    });

    test(
      '21. Factual answers for Machine Learning and Interview preparation',
      () async {
        // Machine Learning
        final mlRes = await aiService.generateResponse(
          prompt: 'What is Machine Learning?',
          history: [],
        );
        expect(mlRes.toLowerCase(), contains('machine learning'));
        expect(
          mlRes.toLowerCase(),
          anyOf(
            contains('artificial intelligence'),
            contains('patterns'),
            contains('data'),
          ),
        );

        // Interview preparation
        final interviewRes = await aiService.generateResponse(
          prompt: 'How to prepare for an interview?',
          history: [],
        );
        expect(interviewRes.toLowerCase(), contains('interview'));
        expect(
          interviewRes.toLowerCase(),
          anyOf(contains('star'), contains('research')),
        );

        // Machine learning follow up example
        final mlExampleRes = await aiService.generateResponse(
          prompt: 'Explain it with an example.',
          history: [
            ChatMessage.user(text: 'What is Machine Learning?'),
            ChatMessage.miora(text: mlRes),
          ],
        );
        expect(
          mlExampleRes.toLowerCase(),
          anyOf(
            contains('machine learning'),
            contains('spam'),
            contains('model'),
          ),
        );
      },
    );

    test('22. Remote model configuration and detection', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await AiService.isUsingRemoteModel(), isFalse);

      await AiService.setStoredApiKey('test-remote-api-key');
      expect(await AiService.getStoredApiKey(), equals('test-remote-api-key'));
      expect(await AiService.isUsingRemoteModel(), isTrue);

      await AiService.setStoredApiKey(null);
      expect(await AiService.getStoredApiKey(), isNull);
      expect(await AiService.isUsingRemoteModel(), isFalse);
    });
  });
}

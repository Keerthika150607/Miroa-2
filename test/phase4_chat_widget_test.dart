import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miora/core/theme/app_theme.dart';
import 'package:miora/features/chat/chat_screen.dart';
import 'package:miora/models/user_profile.dart';
import 'package:miora/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StorageService.init();
    await storage.saveUserProfile(UserProfile(
      name: 'Maya',
      avatarPreset: '🌿 Nature',
      createdAt: DateTime.now(),
      aiPersonalizationConsent: true,
    ));
  });

  testWidgets('Phase 4: ChatScreen renders header, starters, and sends message', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ChatScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Verify header and intro
    expect(find.text('Miora'), findsOneWidget);
    expect(find.text('Safe & Private Companion'), findsOneWidget);
    expect(find.textContaining('Maya'), findsWidgets);

    // Verify quick conversation starters are shown
    expect(find.text("How are you feeling?"), findsOneWidget);

    // Enter text and tap send
    final inputFinder = find.byType(TextField);
    expect(inputFinder, findsOneWidget);

    await tester.enterText(inputFinder, "I'm feeling overwhelmed today");
    await tester.pump();

    final sendButtonFinder = find.byIcon(Icons.send_rounded);
    expect(sendButtonFinder, findsOneWidget);

    await tester.tap(sendButtonFinder);
    await tester.pump();

    // Verify user message appears in list
    expect(find.text("I'm feeling overwhelmed today"), findsOneWidget);

    // Advance timer to let LocalAiService generate response
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pumpAndSettle();

    // Verify Miora response appears
    expect(find.textContaining('breath'), findsOneWidget);
  });
}

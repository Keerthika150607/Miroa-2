import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miora/core/theme/app_theme.dart';
import 'package:miora/features/diary/diary_screen.dart';
import 'package:miora/models/diary_entry.dart';
import 'package:miora/services/diary_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final diaryService = await DiaryService.init();
    await diaryService.saveEntry(DiaryEntry(
      id: 'test-entry-1',
      title: 'A peaceful rainy afternoon',
      body: 'Listened to the soft droplets against the windowpane and brewed green tea.',
      date: DateTime.now(),
      moodId: 'calm',
      tags: ['Peaceful', 'Tea'],
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    ));
  });

  testWidgets('Phase 5: DiaryScreen renders calendar-first view, write button, and day entries', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const DiaryScreen(),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Verify header and subtitle
    expect(find.text('DIARY'), findsOneWidget);
    expect(find.text('"Your private little corner"'), findsOneWidget);

    // Verify calendar weekdays
    expect(find.text('Sun'), findsOneWidget);
    expect(find.text('Mon'), findsOneWidget);
    expect(find.text('Tue'), findsOneWidget);
    expect(find.text('Wed'), findsOneWidget);
    expect(find.text('Thu'), findsOneWidget);
    expect(find.text('Fri'), findsOneWidget);
    expect(find.text('Sat'), findsOneWidget);

    // Verify "+ Write for this day" button
    expect(find.text('+ Write for this day'), findsOneWidget);

    // Verify loaded entry card
    expect(find.text('A peaceful rainy afternoon'), findsOneWidget);
    expect(find.textContaining('green tea'), findsOneWidget);

    // Verify Month Navigation icons
    expect(find.byIcon(Icons.chevron_left_rounded), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
    expect(find.byIcon(Icons.palette_outlined), findsOneWidget);
  });
}

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miora/main.dart';
import 'package:miora/models/user_profile.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Miora welcome screen smoke test', (WidgetTester tester) async {
    // Build Miora app with onboarding not yet completed
    await tester.pumpWidget(const MioraApp(
      isOnboardingCompleted: false,
      initialProfile: null,
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Verify that Welcome screen elements are rendered
    expect(find.text('Welcome to Miora'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
    expect(find.text('Your space. Your feelings. Your privacy.'), findsOneWidget);
  });

  testWidgets('Miora unlock screen smoke test for returning user', (WidgetTester tester) async {
    final profile = UserProfile(
      name: 'Maya',
      avatarPreset: '🌿 Nature',
      createdAt: DateTime.now(),
      isSetupComplete: true,
    );

    // Build Miora app with onboarding completed
    await tester.pumpWidget(MioraApp(
      isOnboardingCompleted: true,
      initialProfile: profile,
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Verify that Unlock screen elements are rendered
    expect(find.text('Welcome back, Maya'), findsOneWidget);
    expect(find.text('Forgot PIN / Password? Recover via Hobbies'), findsOneWidget);
  });
}

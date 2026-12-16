import 'package:flutter/material.dart';
import 'core/theme/app_theme.dart';
import 'features/onboarding/welcome_screen.dart';
import 'features/security/unlock_screen.dart';
import 'models/user_profile.dart';
import 'services/storage_service.dart';

/// Global navigator key to enable lifecycle-driven app locking
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// App entry point.
/// Initializes local preferences, checks onboarding status, and launches Miora.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize storage service to check if user has already completed onboarding
  final storageService = await StorageService.init();
  final isCompleted = storageService.isOnboardingCompleted();
  final userProfile = isCompleted ? storageService.loadUserProfile() : null;

  runApp(MioraApp(
    isOnboardingCompleted: isCompleted,
    initialProfile: userProfile,
  ));
}

/// Root application widget configuring themes, titles, initial routing,
/// and background lifecycle auto-lock.
class MioraApp extends StatefulWidget {
  final bool isOnboardingCompleted;
  final UserProfile? initialProfile;

  const MioraApp({
    super.key,
    required this.isOnboardingCompleted,
    this.initialProfile,
  });

  @override
  State<MioraApp> createState() => _MioraAppState();
}

class _MioraAppState extends State<MioraApp> with WidgetsBindingObserver {
  DateTime? _lastBackgroundedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _lastBackgroundedAt = DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      _handleAppResume();
    }
  }

  Future<void> _handleAppResume() async {
    if (_lastBackgroundedAt == null) return;

    final elapsed = DateTime.now().difference(_lastBackgroundedAt!);
    _lastBackgroundedAt = null;

    final storage = await StorageService.init();
    if (storage.isOnboardingCompleted()) {
      final profile = storage.loadUserProfile();
      final timeout = Duration(seconds: profile.autoLockSeconds);

      if (elapsed >= timeout) {
        // Push UnlockScreen onto navigator to re-authenticate
        navigatorKey.currentState?.pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => UnlockScreen(userProfile: profile),
          ),
          (route) => false,
        );
      }
    }
  }

  ThemeMode _resolveThemeMode() {
    final pref = widget.initialProfile?.themePreference ?? 'system';
    switch (pref) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Miora',
      debugShowCheckedModeBanner: false,
      // Soothing Nature & Cream Material 3 Themes
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: _resolveThemeMode(),
      // Initial screen: UnlockScreen if setup complete, otherwise Welcome onboarding
      home: widget.isOnboardingCompleted && widget.initialProfile != null
          ? UnlockScreen(userProfile: widget.initialProfile!)
          : const WelcomeScreen(),
    );
  }
}

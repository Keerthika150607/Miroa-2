/// AppConstants houses global constants, disclaimer strings, default hobbies, and security types.
class AppConstants {
  AppConstants._();

  static const String appName = 'Miora';
  static const String appTagline = 'Your Private AI Companion';

  /// Main App Background Image (Vibrant Watercolor Abstract)
  static const String mainAppBackgroundAsset = 'assets/images/app_background.png';
  static const String mainAppBackgroundUrl =
      'https://img.magnific.com/free-photo/enchanted-pathway-luminous-journey-through-nature-s-embrace_23-2151986954.jpg?semt=ais_hybrid&w=740&q=80';

  /// Diary Default Background Image (Vintage Parchment with Red Roses)
  static const String diaryDefaultBackgroundAsset = 'assets/images/diary_background.png';
  static const String diaryDefaultBackgroundUrl =
      'https://i.pinimg.com/236x/38/75/64/3875648eb63a2a392a4d8cce4f1936d3.jpg';

  /// Honest Privacy Statement (Required exact wording)
  static const String privacyStatement =
      'Your personal data is stored securely on your device. When AI features are enabled, some conversation data may be sent to the selected AI service.';

  /// Honest AI Disclaimer (Clear boundary that Miora is AI, not human, not a therapist)
  static const String aiDisclaimer =
      'Miora is an AI companion designed for emotional support, mood tracking, and gentle reflection. Miora is not human, does not replace real friends or family, and is not a medical doctor or licensed therapist. If you are experiencing severe distress, please connect with a qualified professional or reach out to trusted people in your life.';

  /// Default Hobbies for onboarding selection
  static const List<String> defaultHobbies = [
    'Cricket',
    'Movies',
    'Music',
    'Gaming',
    'Cooking',
    'Travel',
    'Reading',
  ];

  /// Available avatar presets for the profile screen (icon names and soft colors)
  static const List<String> avatarPresets = [
    '🌿 Nature',
    '☕ Calm',
    '🎨 Creative',
    '🎧 Music',
    '✨ Sparkle',
    '🌙 Night',
  ];
}

/// Supported security lock types for Miora
enum LockType {
  pin,
  password,
  pattern;

  String get displayName {
    switch (this) {
      case LockType.pin:
        return '4-6 Digit PIN';
      case LockType.password:
        return 'Alphanumeric Password';
      case LockType.pattern:
        return '3x3 Visual Pattern';
    }
  }

  String get description {
    switch (this) {
      case LockType.pin:
        return 'Quick, numeric passcode to unlock Miora';
      case LockType.password:
        return 'Strong text password with letters and numbers';
      case LockType.pattern:
        return 'Connect dots on a 3x3 pattern grid';
    }
  }
}

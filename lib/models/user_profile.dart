import 'dart:convert';

/// UserProfile holds non-sensitive user profile information, preferences, and onboarding state.
class UserProfile {
  final String name;
  final List<String> hobbies;
  final String avatarPreset;
  final String bio;
  final String themePreference; // 'system', 'light', or 'dark'
  final bool isSetupComplete;
  final DateTime createdAt;
  final bool aiPersonalizationConsent;
  final int autoLockSeconds; // 0 = immediately, 30 = 30s, 60 = 1 min, 300 = 5 min

  const UserProfile({
    required this.name,
    this.hobbies = const [],
    this.avatarPreset = '🌿 Nature',
    this.bio = '',
    this.themePreference = 'system',
    this.isSetupComplete = false,
    required this.createdAt,
    this.aiPersonalizationConsent = true,
    this.autoLockSeconds = 30,
  });

  /// Factory constructor to create an empty/initial profile
  factory UserProfile.empty() {
    return UserProfile(
      name: '',
      hobbies: const [],
      avatarPreset: '🌿 Nature',
      bio: '',
      themePreference: 'system',
      isSetupComplete: false,
      createdAt: DateTime.now(),
      aiPersonalizationConsent: true,
      autoLockSeconds: 30,
    );
  }

  /// Copies existing profile with updated fields
  UserProfile copyWith({
    String? name,
    List<String>? hobbies,
    String? avatarPreset,
    String? bio,
    String? themePreference,
    bool? isSetupComplete,
    DateTime? createdAt,
    bool? aiPersonalizationConsent,
    int? autoLockSeconds,
  }) {
    return UserProfile(
      name: name ?? this.name,
      hobbies: hobbies ?? this.hobbies,
      avatarPreset: avatarPreset ?? this.avatarPreset,
      bio: bio ?? this.bio,
      themePreference: themePreference ?? this.themePreference,
      isSetupComplete: isSetupComplete ?? this.isSetupComplete,
      createdAt: createdAt ?? this.createdAt,
      aiPersonalizationConsent:
          aiPersonalizationConsent ?? this.aiPersonalizationConsent,
      autoLockSeconds: autoLockSeconds ?? this.autoLockSeconds,
    );
  }

  /// Converts model to Map for JSON encoding
  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'hobbies': hobbies,
      'avatarPreset': avatarPreset,
      'bio': bio,
      'themePreference': themePreference,
      'isSetupComplete': isSetupComplete,
      'createdAt': createdAt.toIso8601String(),
      'aiPersonalizationConsent': aiPersonalizationConsent,
      'autoLockSeconds': autoLockSeconds,
    };
  }

  /// Creates model from Map
  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      name: map['name'] as String? ?? '',
      hobbies: (map['hobbies'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? const [],
      avatarPreset: map['avatarPreset'] as String? ?? '🌿 Nature',
      bio: map['bio'] as String? ?? '',
      themePreference: map['themePreference'] as String? ?? 'system',
      isSetupComplete: map['isSetupComplete'] as bool? ?? false,
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      aiPersonalizationConsent: map['aiPersonalizationConsent'] as bool? ?? true,
      autoLockSeconds: map['autoLockSeconds'] as int? ?? 30,
    );
  }

  /// Converts to JSON string
  String toJson() => jsonEncode(toMap());

  /// Creates model from JSON string
  factory UserProfile.fromJson(String source) {
    try {
      final map = jsonDecode(source) as Map<String, dynamic>;
      return UserProfile.fromMap(map);
    } catch (_) {
      return UserProfile.empty();
    }
  }
}

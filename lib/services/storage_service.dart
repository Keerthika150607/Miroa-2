import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_profile.dart';

/// StorageService manages local non-sensitive application state,
/// including user profile info, theme preferences, and onboarding completion.
class StorageService {
  static const String _keyUserProfile = 'miora_user_profile';
  static const String _keyOnboardingDone = 'miora_onboarding_completed';

  final SharedPreferences _prefs;

  StorageService(this._prefs);

  /// Factory constructor to initialize SharedPreferences asynchronously
  static Future<StorageService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return StorageService(prefs);
  }

  /// Saves the user profile model to SharedPreferences as JSON
  Future<bool> saveUserProfile(UserProfile profile) async {
    return await _prefs.setString(_keyUserProfile, profile.toJson());
  }

  /// Loads the user profile model from SharedPreferences
  UserProfile loadUserProfile() {
    final rawJson = _prefs.getString(_keyUserProfile);
    if (rawJson == null || rawJson.isEmpty) {
      return UserProfile.empty();
    }
    return UserProfile.fromJson(rawJson);
  }

  /// Checks if the user has completed full onboarding and security setup
  bool isOnboardingCompleted() {
    return _prefs.getBool(_keyOnboardingDone) ?? false;
  }

  /// Marks onboarding and security setup as completed
  Future<bool> setOnboardingCompleted(bool completed) async {
    return await _prefs.setBool(_keyOnboardingDone, completed);
  }

  /// Clears all stored local preferences (for reset/delete data)
  Future<bool> clearAll() async {
    return await _prefs.clear();
  }
}

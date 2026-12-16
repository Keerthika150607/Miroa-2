import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/miora_card.dart';
import '../../core/widgets/sanctuary_background.dart';
import '../../models/user_profile.dart';
import '../../services/ai_service.dart';
import '../../services/biometric_service.dart';
import '../../services/chat_service.dart';
import '../../services/diary_service.dart';
import '../../services/mood_service.dart';
import '../../services/reminder_service.dart';
import '../../services/security_service.dart';
import '../../services/storage_service.dart';
import '../../services/trusted_people_service.dart';
import '../chat/chat_history_screen.dart';
import '../diary/diary_customization_sheet.dart';
import '../onboarding/welcome_screen.dart';
import '../profile/profile_edit_screen.dart';
import '../security/recovery_code_screen.dart';
import '../security/security_setup_screen.dart';
import '../trusted_people/trusted_people_screen.dart';

/// SettingsScreen provides organized preferences across Account, Privacy & Local Data,
/// Appearance, Diary & Reminders, AI Companion, Security & Auto-Lock, and About & Helplines.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  StorageService? _storage;
  final SecurityService _securityService = SecurityService();
  final BiometricService _biometricService = BiometricService();
  ReminderService? _reminderService;
  DiaryService? _diaryService;
  ChatService? _chatService;

  UserProfile _profile = UserProfile.empty();
  bool _isBiometricEnabled = false;
  bool _isBiometricAvailable = false;
  bool _isReminderEnabled = true;
  String _formattedReminderTime = '8:00 PM';
  bool _hasGeminiKey = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllSettings();
  }

  Future<void> _loadAllSettings() async {
    setState(() => _isLoading = true);

    final storage = await StorageService.init();
    final reminder = await ReminderService.init();
    final diary = await DiaryService.init();
    final chat = await ChatService.init();

    final profile = storage.loadUserProfile();
    final bioEnabled = await _biometricService.isBiometricEnabled();
    final bioAvail = await _biometricService.isBiometricAvailable();
    final reminderOn = await reminder.isReminderEnabled();
    final diarySettings = await diary.getDiarySettings();
    final storedKey = await AiService.getStoredApiKey();

    if (mounted) {
      setState(() {
        _storage = storage;
        _reminderService = reminder;
        _diaryService = diary;
        _chatService = chat;
        _profile = profile;
        _isBiometricEnabled = bioEnabled;
        _isBiometricAvailable = bioAvail;
        _isReminderEnabled = reminderOn;
        _formattedReminderTime = diarySettings.formattedReminderTime;
        _hasGeminiKey = storedKey != null && storedKey.isNotEmpty;
        _isLoading = false;
      });
    }
  }

  Future<void> _saveProfile(UserProfile updated) async {
    setState(() => _profile = updated);
    await _storage?.saveUserProfile(updated);
  }

  Future<void> _toggleBiometrics(bool enabled) async {
    if (enabled) {
      final verified = await _biometricService.authenticate(
        reason: 'Verify fingerprint to enable biometric unlock',
      );
      if (verified) {
        setState(() => _isBiometricEnabled = true);
        await _biometricService.setBiometricEnabled(true);
      } else {
        setState(() => _isBiometricEnabled = false);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Biometric verification cancelled or failed.'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } else {
      setState(() => _isBiometricEnabled = false);
      await _biometricService.setBiometricEnabled(false);
    }
  }

  Future<void> _toggleReminders(bool enabled) async {
    setState(() => _isReminderEnabled = enabled);
    await _reminderService?.setReminderEnabled(enabled);
  }

  Future<void> _changeAutoLockTimeout() async {
    final options = [
      {'label': 'Immediately upon backgrounding', 'seconds': 0},
      {'label': 'After 30 seconds', 'seconds': 30},
      {'label': 'After 1 minute', 'seconds': 60},
      {'label': 'After 5 minutes', 'seconds': 300},
    ];

    final selected = await showDialog<int>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Auto-Lock Timeout'),
        children: options.map((opt) {
          final secs = opt['seconds'] as int;
          final isSelected = _profile.autoLockSeconds == secs;
          return SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop(secs),
            child: Row(
              children: [
                Icon(
                  isSelected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: isSelected ? AppColors.lightPrimary : null,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(opt['label'] as String)),
              ],
            ),
          );
        }).toList(),
      ),
    );

    if (selected != null && mounted) {
      await _saveProfile(_profile.copyWith(autoLockSeconds: selected));
    }
  }

  Future<void> _changeThemePreference() async {
    final options = [
      {'label': 'System Adaptive (Auto)', 'value': 'system'},
      {'label': 'Light Mode (Warm Ivory & Sage)', 'value': 'light'},
      {'label': 'Dark Mode (Deep Slate & Sage)', 'value': 'dark'},
    ];

    final selected = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Theme Preference'),
        children: options.map((opt) {
          final val = opt['value'] as String;
          final isSelected = _profile.themePreference == val;
          return SimpleDialogOption(
            onPressed: () => Navigator.of(ctx).pop(val),
            child: Row(
              children: [
                Icon(
                  isSelected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: isSelected ? AppColors.lightPrimary : null,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(opt['label'] as String)),
              ],
            ),
          );
        }).toList(),
      ),
    );

    if (selected != null && mounted) {
      await _saveProfile(_profile.copyWith(themePreference: selected));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Theme updated to $selected.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _clearChatHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Chat History?'),
        content: const Text(
          'This will permanently erase active and archived AI conversation logs from your device. Your diary and mood check-ins will remain safe.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Clear Chat'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _chatService?.clearAllChatData();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Conversation history has been erased.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _clearDiary() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear Diary Entries?'),
        content: const Text(
          'This will permanently erase all your private diary reflections from this device. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Erase Diary'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _diaryService?.clearAllEntries();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Diary entries have been erased.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _factoryResetAllData() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset All Sanctuary Data?'),
        content: const Text(
          'This will permanently delete all your encrypted data, security PIN/passwords, moods, journal entries, contacts, and chat history. Miora will restart as fresh onboarding.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Wipe All Data'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      final storage = await StorageService.init();
      final moodService = await MoodService.init();
      final trustedService = await TrustedPeopleService.init();

      await storage.clearAll();
      await _securityService.clearAllSecurityData();
      await moodService.clearAllMoods();
      await trustedService.clearAllTrustedPeople();
      await _chatService?.clearAllChatData();
      await _diaryService?.clearAllEntries();

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
        );
      }
    }
  }

  Future<void> _configureGeminiApiKey() async {
    final currentKey = await AiService.getStoredApiKey() ?? '';
    final controller = TextEditingController(text: currentKey);

    if (!mounted) return;

    final updatedKey = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome_rounded, color: AppColors.lightPrimary),
            SizedBox(width: 8),
            Text('Gemini AI API Key'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Optionally connect Google Gemini Generative AI for real-time generative responses. Leave blank to use Miora\'s built-in offline companion engine.',
                style: TextStyle(fontSize: 13, height: 1.4),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                decoration: InputDecoration(
                  hintText: 'Paste Gemini API Key (e.g. AIzaSy...)',
                  labelText: 'API Key (Optional)',
                  suffixIcon: IconButton(
                    icon: const Icon(Icons.clear, size: 18),
                    onPressed: () => controller.clear(),
                  ),
                ),
                obscureText: true,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(null),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text.trim()),
            child: const Text('Save Key'),
          ),
        ],
      ),
    );

    if (updatedKey != null) {
      await AiService.setStoredApiKey(updatedKey);
      setState(() {
        _hasGeminiKey = updatedKey.isNotEmpty;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              updatedKey.isNotEmpty
                  ? 'Gemini API key enabled for real-time responses.'
                  : 'Switched to built-in intelligent companion engine.',
            ),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showHelplinesDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.health_and_safety_outlined, color: AppColors.warning),
            SizedBox(width: 8),
            Text('Crisis Helplines'),
          ],
        ),
        content: const SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Free, confidential support is available 24/7:',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
              SizedBox(height: 12),
              Text(
                '• US & Canada: Call or text 988 (Suicide & Crisis Lifeline)',
              ),
              SizedBox(height: 6),
              Text('• Crisis Text Line: Text HOME to 741741'),
              SizedBox(height: 6),
              Text('• UK: Call 111 (NHS) or 116 123 (Samaritans)'),
              SizedBox(height: 6),
              Text('• EU & International: Call 112 for emergency dispatch'),
              SizedBox(height: 12),
              Text(
                'Remember, reaching out to someone in your trusted circle or a qualified professional is always a courageous step.',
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
        ],
      ),
    );
  }

  String _getAutoLockLabel(int seconds) {
    switch (seconds) {
      case 0:
        return 'Immediately';
      case 30:
        return '30 Seconds';
      case 60:
        return '1 Minute';
      case 300:
        return '5 Minutes';
      default:
        return '${seconds}s';
    }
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
          title: const Text('Settings & Preferences'),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20.0,
                        vertical: 16.0,
                      ),
                      children: [
                        // 1. Account & Identity
                        _buildSectionTitle(theme, 'Account & Profile'),
                        MioraCard(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            children: [
                              _buildSettingsTile(
                                icon: Icons.person_outline_rounded,
                                title: 'Profile Information',
                                subtitle:
                                    '${_profile.name.isNotEmpty ? _profile.name : "Friend"} • ${_profile.avatarPreset}',
                                onTap: () async {
                                  final updated = await Navigator.of(context)
                                      .push<UserProfile>(
                                        MaterialPageRoute(
                                          builder: (_) => ProfileEditScreen(
                                            userProfile: _profile,
                                          ),
                                        ),
                                      );
                                  if (updated != null) {
                                    _saveProfile(updated);
                                  }
                                },
                              ),
                              _buildDivider(isDark),
                              _buildSettingsTile(
                                icon: Icons.people_outline_rounded,
                                title: 'Trusted People Circle',
                                subtitle: 'Manage friends & emergency contacts',
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          const TrustedPeopleScreen(),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // 2. Privacy & Data Control
                        _buildSectionTitle(theme, 'Privacy & Local Storage'),
                        MioraCard(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            children: [
                              _buildSettingsTile(
                                icon: Icons.shield_outlined,
                                title: 'Privacy Statement',
                                subtitle: 'Your moods, diary, and chats remain on your device',
                                onTap: () {
                                  showDialog(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('Miora Privacy'),
                                      content: const Text(
                                        AppConstants.privacyStatement,
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(),
                                          child: const Text('Close'),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                              _buildDivider(isDark),
                              _buildSettingsTile(
                                icon: Icons.chat_bubble_outline_rounded,
                                title: 'Clear Chat History',
                                subtitle: 'Erase conversation logs while keeping diary',
                                onTap: _clearChatHistory,
                              ),
                              _buildDivider(isDark),
                              _buildSettingsTile(
                                icon: Icons.book_outlined,
                                title: 'Clear Diary Entries',
                                subtitle:
                                    'Permanently remove all journal entries',
                                onTap: _clearDiary,
                              ),
                              _buildDivider(isDark),
                              _buildSettingsTile(
                                icon: Icons.delete_forever_rounded,
                                title: 'Reset All Data & Start Fresh',
                                subtitle: 'Wipe all security keys, entries, and settings',
                                trailing: const Icon(
                                  Icons.warning_amber_rounded,
                                  color: AppColors.error,
                                  size: 20,
                                ),
                                onTap: _factoryResetAllData,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // 3. Security & Auto-Lock
                        _buildSectionTitle(theme, 'Security & Authentication'),
                        MioraCard(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            children: [
                              _buildSettingsTile(
                                icon: Icons.lock_reset_rounded,
                                title: 'Change Primary Lock',
                                subtitle:
                                    'Update your PIN, Password, or Pattern',
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => SecuritySetupScreen(
                                        pendingProfile: _profile,
                                      ),
                                    ),
                                  );
                                },
                              ),
                              _buildDivider(isDark),
                              _buildSettingsTile(
                                icon: Icons.fingerprint_rounded,
                                title: 'Biometric Unlock',
                                subtitle: _isBiometricAvailable
                                    ? 'Unlock with Fingerprint or Face ID'
                                    : 'Biometric sensor unavailable on this device',
                                trailing: Switch(
                                  value:
                                      _isBiometricEnabled &&
                                      _isBiometricAvailable,
                                  onChanged: _isBiometricAvailable
                                      ? (val) => _toggleBiometrics(val)
                                      : null,
                                ),
                              ),
                              _buildDivider(isDark),
                              _buildSettingsTile(
                                icon: Icons.timer_outlined,
                                title: 'Auto-Lock Timeout',
                                subtitle: _getAutoLockLabel(
                                  _profile.autoLockSeconds,
                                ),
                                onTap: _changeAutoLockTimeout,
                              ),
                              _buildDivider(isDark),
                              _buildSettingsTile(
                                icon: Icons.vpn_key_outlined,
                                title: 'View Emergency Recovery Key Screen',
                                subtitle:
                                    'Display your one-time recovery key setup',
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => RecoveryCodeScreen(
                                        userProfile: _profile,
                                        recoveryCode: 'MIOR-CARE-SAFE',
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // 4. Appearance
                        _buildSectionTitle(theme, 'Appearance & Theme'),
                        MioraCard(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            children: [
                              _buildSettingsTile(
                                icon: Icons.palette_outlined,
                                title: 'Theme Mode',
                                subtitle: _profile.themePreference == 'dark'
                                    ? 'Dark Mode (Deep Slate & Sage)'
                                    : (_profile.themePreference == 'light'
                                          ? 'Light Mode (Warm Ivory & Sage)'
                                          : 'System Adaptive'),
                                onTap: _changeThemePreference,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // 5. Diary & Reminders
                        _buildSectionTitle(
                          theme,
                          'Diary Preferences & Reminders',
                        ),
                        MioraCard(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            children: [
                              _buildSettingsTile(
                                icon: Icons.notifications_none_rounded,
                                title: 'Daily Reflection Reminder',
                                subtitle:
                                    'Gentle prompt at $_formattedReminderTime',
                                trailing: Switch(
                                  value: _isReminderEnabled,
                                  onChanged: (val) => _toggleReminders(val),
                                ),
                              ),
                              _buildDivider(isDark),
                              _buildSettingsTile(
                                icon: Icons.tune_rounded,
                                title: 'Diary Customization & Fonts',
                                subtitle:
                                    'Configure typography and reading size',
                                onTap: () async {
                                  await DiaryCustomizationSheet.show(context);
                                  _loadAllSettings();
                                },
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // 6. AI Companion Settings
                        _buildSectionTitle(theme, 'AI Companion & Reflection'),
                        MioraCard(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            children: [
                              _buildSettingsTile(
                                icon: Icons.psychology_outlined,
                                title: 'Personalized Context in Chat',
                                subtitle: 'Allow Miora to refer to your name and today’s mood',
                                trailing: Switch(
                                  value: _profile.aiPersonalizationConsent,
                                  onChanged: (val) => _saveProfile(
                                    _profile.copyWith(
                                      aiPersonalizationConsent: val,
                                    ),
                                  ),
                                ),
                              ),
                              _buildDivider(isDark),
                              _buildSettingsTile(
                                icon: Icons.auto_awesome_rounded,
                                title: 'Google Gemini AI (Optional)',
                                subtitle: _hasGeminiKey
                                    ? 'Active: Google Gemini Generative AI'
                                    : 'Active: Built-in Intelligent Companion',
                                trailing: Icon(
                                  _hasGeminiKey
                                      ? Icons.check_circle_rounded
                                      : Icons.tune_rounded,
                                  color: _hasGeminiKey
                                      ? AppColors.success
                                      : (isDark
                                            ? AppColors.darkTextSecondary
                                            : AppColors.lightTextSecondary),
                                  size: 20,
                                ),
                                onTap: _configureGeminiApiKey,
                              ),
                              _buildDivider(isDark),
                              _buildSettingsTile(
                                icon: Icons.history_rounded,
                                title: 'Archived Conversations',
                                subtitle:
                                    'View past chats and saved reflections',
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const ChatHistoryScreen(),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // 7. About & Helplines
                        _buildSectionTitle(theme, 'Support, Safety & About'),
                        MioraCard(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Column(
                            children: [
                              _buildSettingsTile(
                                icon: Icons.health_and_safety_outlined,
                                title: '24/7 Crisis Resources & Helplines',
                                subtitle: 'National hotlines & confidential lifelines',
                                onTap: _showHelplinesDialog,
                              ),
                              _buildDivider(isDark),
                              _buildSettingsTile(
                                icon: Icons.info_outline_rounded,
                                title: 'AI Companion Boundaries Disclaimer',
                                subtitle: 'Miora is an emotional companion, not a licensed therapist',
                                onTap: () {
                                  showDialog(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: const Text('Miora AI Disclaimer'),
                                      content: const Text(
                                        AppConstants.aiDisclaimer,
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(),
                                          child: const Text('Understood'),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              ),
                              _buildDivider(isDark),
                              _buildSettingsTile(
                                icon: Icons.code_rounded,
                                title: 'Version',
                                subtitle: 'Miora 1.0.0 (Build 1)',
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 36),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(ThemeData theme, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4.0, bottom: 8.0, top: 4.0),
      child: Text(
        title,
        style: theme.textTheme.titleSmall?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    required String subtitle,
    VoidCallback? onTap,
    Widget? trailing,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
      ),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing:
          trailing ??
          (onTap != null
              ? const Icon(Icons.arrow_forward_ios_rounded, size: 14)
              : null),
      onTap: onTap,
    );
  }

  Widget _buildDivider(bool isDark) {
    return Divider(
      height: 1,
      color: isDark
          ? AppColors.darkBorder.withValues(alpha: 0.5)
          : AppColors.lightBorder.withValues(alpha: 0.6),
    );
  }
}

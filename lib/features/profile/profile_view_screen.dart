import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/miora_card.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/sanctuary_background.dart';
import '../../models/user_profile.dart';
import '../../services/diary_service.dart';
import '../../services/mood_service.dart';
import '../../services/storage_service.dart';
import '../../services/trusted_people_service.dart';
import '../security/unlock_screen.dart';
import '../settings/settings_screen.dart';
import 'profile_edit_screen.dart';

/// ProfileViewScreen displays the user's sanctuary identity, bio, joy/hobbies,
/// sanctuary activity stats, and direct links to profile editing, settings, and app lock.
class ProfileViewScreen extends StatefulWidget {
  final UserProfile? userProfile;

  const ProfileViewScreen({
    super.key,
    this.userProfile,
  });

  @override
  State<ProfileViewScreen> createState() => _ProfileViewScreenState();
}

class _ProfileViewScreenState extends State<ProfileViewScreen> {
  UserProfile? _profile;
  int _moodCount = 0;
  int _diaryCount = 0;
  int _trustedCount = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfileAndStats();
  }

  Future<void> _loadProfileAndStats() async {
    setState(() => _isLoading = true);

    final storage = await StorageService.init();
    final moodService = await MoodService.init();
    final diaryService = await DiaryService.init();
    final trustedService = await TrustedPeopleService.init();

    final profile = widget.userProfile ?? storage.loadUserProfile();
    final moods = await moodService.getMoodEntries();
    final diary = await diaryService.getEntries();
    final trusted = await trustedService.getTrustedPeople();

    if (mounted) {
      setState(() {
        _profile = profile;
        _moodCount = moods.length;
        _diaryCount = diary.length;
        _trustedCount = trusted.length;
        _isLoading = false;
      });
    }
  }

  Future<void> _editProfile() async {
    if (_profile == null) return;
    final updated = await Navigator.of(context).push<UserProfile>(
      MaterialPageRoute(
        builder: (_) => ProfileEditScreen(userProfile: _profile!),
      ),
    );

    if (updated != null && mounted) {
      setState(() {
        _profile = updated;
      });
    }
  }

  void _lockApp() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => UnlockScreen(userProfile: _profile),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final profile = _profile ?? UserProfile.empty();

    return SanctuaryBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: const Text('My Sanctuary Profile'),
          actions: [
            IconButton(
              tooltip: 'Edit Profile',
              icon: const Icon(Icons.edit_outlined),
              onPressed: _editProfile,
            ),
            IconButton(
              tooltip: 'Settings',
              icon: const Icon(Icons.settings_outlined),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20.0,
                      vertical: 16.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Profile Identity Header Card
                        MioraCard(
                          child: Column(
                            children: [
                              ProfileAvatar(
                                avatarPreset: profile.avatarPreset,
                                size: 88,
                                showEditBadge: true,
                                onTap: _editProfile,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                profile.name.isNotEmpty
                                    ? profile.name
                                    : 'Miora Friend',
                                style: theme.textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Private Emotional Sanctuary Profile',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                ),
                              ),
                              if (profile.bio.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? AppColors.darkCardElevated
                                        : AppColors.lightBackground,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    '"${profile.bio}"',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      fontStyle: FontStyle.italic,
                                      color: isDark
                                          ? AppColors.darkTextPrimary
                                          : AppColors.lightTextPrimary,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              OutlinedButton.icon(
                                onPressed: _editProfile,
                                icon: const Icon(Icons.edit_rounded, size: 16),
                                label: const Text('Edit Profile & Joy Topics'),
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(double.infinity, 44),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Sanctuary Activity Stats Row
                        Row(
                          children: [
                            _buildStatCard(
                              context,
                              title: 'Mood Logs',
                              count: _moodCount.toString(),
                              icon: Icons.insights_rounded,
                              color: AppColors.moodHappy,
                            ),
                            const SizedBox(width: 10),
                            _buildStatCard(
                              context,
                              title: 'Diary Entries',
                              count: _diaryCount.toString(),
                              icon: Icons.book_rounded,
                              color: AppColors.moodCalm,
                            ),
                            const SizedBox(width: 10),
                            _buildStatCard(
                              context,
                              title: 'Support Circle',
                              count: _trustedCount.toString(),
                              icon: Icons.favorite_rounded,
                              color: AppColors.moodLonely,
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Hobbies & Joy Section
                        if (profile.hobbies.isNotEmpty) ...[
                          MioraCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.auto_awesome_rounded,
                                      size: 18,
                                      color: isDark
                                          ? AppColors.darkPrimary
                                          : AppColors.lightPrimary,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'My Joy & Hobbies',
                                      style: theme.textTheme.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: profile.hobbies.map((hobby) {
                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 8,
                                      ),
                                      decoration: BoxDecoration(
                                        color: isDark
                                            ? AppColors.darkPrimaryContainer
                                                .withValues(alpha: 0.6)
                                            : AppColors.lightPrimaryContainer
                                                .withValues(alpha: 0.7),
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      child: Text(
                                        hobby,
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? AppColors.darkOnPrimaryContainer
                                              : AppColors.lightOnPrimaryContainer,
                                        ),
                                      ),
                                    );
                                  }).toList(),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 20),
                        ],

                        // Settings & Security Shortcuts
                        MioraCard(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Column(
                            children: [
                              ListTile(
                                leading: Icon(
                                  Icons.settings_outlined,
                                  color: isDark
                                      ? AppColors.darkPrimary
                                      : AppColors.lightPrimary,
                                ),
                                title: const Text(
                                  'Settings & Preferences',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                trailing: const Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 14,
                                ),
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const SettingsScreen(),
                                    ),
                                  );
                                },
                              ),
                              Divider(
                                height: 1,
                                color: isDark
                                    ? AppColors.darkBorder
                                    : AppColors.lightBorder,
                              ),
                              ListTile(
                                leading: const Icon(
                                  Icons.lock_outline_rounded,
                                  color: AppColors.moodLonely,
                                ),
                                title: const Text(
                                  'Lock Miora Now',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: const Text('Require passcode upon return'),
                                trailing: const Icon(
                                  Icons.arrow_forward_ios_rounded,
                                  size: 14,
                                ),
                                onTap: _lockApp,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String count,
    required IconData icon,
    required Color color,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Expanded(
      child: MioraCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(height: 8),
            Text(
              count,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                fontSize: 11,
                color: isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

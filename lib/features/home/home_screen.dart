import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/miora_button.dart';
import '../../core/widgets/miora_card.dart';
import '../../core/widgets/mood_card.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/quick_action_card.dart';
import '../../core/widgets/sanctuary_background.dart';
import '../../core/widgets/section_header.dart';
import '../../models/mood_entry.dart';
import '../../models/user_profile.dart';
import '../../services/mood_service.dart';
import '../../services/security_service.dart';
import '../../services/storage_service.dart';
import '../../services/trusted_people_service.dart';
import '../chat/chat_screen.dart';
import '../diary/diary_screen.dart';
import '../mood/mood_history_screen.dart';
import '../onboarding/welcome_screen.dart';
import '../profile/profile_view_screen.dart';
import '../security/unlock_screen.dart';
import '../settings/settings_screen.dart';
import '../trusted_people/trusted_people_screen.dart';

/// HomeScreen is Miora's primary emotional sanctuary dashboard.
/// Features personal time-based greeting, today's date, interactive daily mood check-in,
/// today's reflection summary, "Talk to Miora" hero CTA, and peaceful sanctuary spaces
/// layered over the Enchanted Pathway / Night Garden background.
class HomeScreen extends StatefulWidget {
  final UserProfile userProfile;

  const HomeScreen({
    super.key,
    required this.userProfile,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  MoodService? _moodService;
  MoodEntry? _todayMood;
  String _reflectionSummary = 'Check in whenever you feel ready. Every feeling has a safe place here.';

  // Selected mood index (default to Calm: index 1)
  int _selectedMoodIndex = 1;
  final TextEditingController _noteController = TextEditingController();
  final Set<String> _selectedTags = {};
  bool _isSavingMood = false;
  bool _showDetailsForm = false;

  // Suggested tags per mood
  final Map<String, List<String>> _moodSuggestedTags = {
    'happy': ['Grateful', 'Excited', 'Proud', 'Loved', 'Energized'],
    'calm': ['Peaceful', 'Relaxed', 'Mindful', 'Content', 'Grounded'],
    'okay': ['Steady', 'Neutral', 'Fine', 'Routine', 'Managing'],
    'bored': ['Unfocused', 'Idle', 'Restless', 'Seeking Joy', 'Quiet'],
    'lonely': ['Distant', 'Disconnected', 'Missing Someone', 'Quiet', 'Reflective'],
    'anxious': ['Overwhelmed', 'Stressed', 'Racing Thoughts', 'Tense', 'Uncertain'],
    'sad': ['Heavy', 'Tired', 'Grieving', 'Vulnerable', 'Down'],
    'angry': ['Frustrated', 'Irritated', 'Tense', 'Misunderstood', 'Need Space'],
  };

  @override
  void initState() {
    super.initState();
    _initData();
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _initData() async {
    final service = await MoodService.init();
    final today = await service.getTodayMoodEntry();
    final summary = await service.getWeeklyReflectionSummary();

    if (mounted) {
      setState(() {
        _moodService = service;
        _todayMood = today;
        _reflectionSummary = summary;

        if (today != null) {
          final idx = MoodItem.allMoods.indexWhere((m) => m.id == today.moodId);
          if (idx >= 0) _selectedMoodIndex = idx;
          _noteController.text = today.note;
          _selectedTags.clear();
          _selectedTags.addAll(today.tags);
          if (today.tags.isNotEmpty || today.note.isNotEmpty) {
            _showDetailsForm = true;
          }
        }
      });
    }
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good morning';
    } else if (hour < 17) {
      return 'Good afternoon';
    } else {
      return 'Good evening';
    }
  }

  String _getFormattedDate() {
    final now = DateTime.now();
    const weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${weekdays[now.weekday - 1]}, ${months[now.month - 1]} ${now.day}';
  }

  Future<void> _saveMoodCheckIn() async {
    if (_moodService == null) return;

    setState(() => _isSavingMood = true);

    final selectedMood = MoodItem.allMoods[_selectedMoodIndex];
    final entry = MoodEntry(
      id: _todayMood?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
      timestamp: DateTime.now(),
      moodId: selectedMood.id,
      tags: _selectedTags.toList(),
      note: _noteController.text.trim(),
    );

    await _moodService!.saveMoodEntry(entry);
    final updatedToday = await _moodService!.getTodayMoodEntry();
    final updatedSummary = await _moodService!.getWeeklyReflectionSummary();

    if (mounted) {
      setState(() {
        _todayMood = updatedToday;
        _reflectionSummary = updatedSummary;
        _isSavingMood = false;
        _showDetailsForm = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Mood saved: ${selectedMood.label} ${selectedMood.emoji}'),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  void _lockMiora() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => UnlockScreen(userProfile: widget.userProfile),
      ),
      (route) => false,
    );
  }

  Future<void> _resetForTesting() async {
    final shouldReset = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reset All Data?'),
        content: const Text(
          'This will clear local storage, moods, and security keys so you can test the entire flow from the beginning.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              minimumSize: const Size(100, 44),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Reset All'),
          ),
        ],
      ),
    );

    if (shouldReset == true && mounted) {
      final storage = await StorageService.init();
      final security = SecurityService();
      final moodService = await MoodService.init();
      final trustedService = await TrustedPeopleService.init();

      await storage.clearAll();
      await security.clearAllSecurityData();
      await moodService.clearAllMoods();
      await trustedService.clearAllTrustedPeople();

      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const WelcomeScreen()),
          (route) => false,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final selectedMood = MoodItem.allMoods[_selectedMoodIndex];
    final currentTagSuggestions = _moodSuggestedTags[selectedMood.id] ?? [];

    return SanctuaryBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleSpacing: 20,
          title: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isDark
                      ? AppColors.darkPrimaryContainer
                      : AppColors.lightPrimaryContainer,
                ),
                child: Center(
                  child: Icon(
                    Icons.spa_rounded,
                    color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                    size: 18,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              const Text(
                'Miora',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
              ),
            ],
          ),
          actions: [
            IconButton(
              tooltip: 'Lock Miora',
              icon: const Icon(Icons.lock_outline_rounded),
              onPressed: _lockMiora,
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
            IconButton(
              tooltip: 'Reset Data (Test)',
              icon: const Icon(Icons.restart_alt_rounded),
              onPressed: _resetForTesting,
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 640),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                  // ==========================================
                  // 1. TOP GREETING & DATE CARD (Frosted Glass)
                  // ==========================================
                  MioraCard(
                    isGlass: true,
                    child: Row(
                      children: [
                        ProfileAvatar(
                          avatarPreset: widget.userProfile.avatarPreset,
                          size: 64,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => ProfileViewScreen(
                                  userProfile: widget.userProfile,
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _getFormattedDate(),
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextTertiary
                                      : AppColors.lightTextSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_getGreeting()}, ${widget.userProfile.name.isNotEmpty ? widget.userProfile.name : "Friend"}!',
                                style: theme.textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 19,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Take a gentle breath. You are in a safe space.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ==========================================
                  // 2. DAILY MOOD CHECK-IN SECTION
                  // ==========================================
                  SectionHeader(
                    title: 'How are you feeling today?',
                    subtitle: _todayMood != null
                        ? 'Checked in as ${_todayMood!.moodItem.label} ${_todayMood!.moodItem.emoji}. Tap any mood to update.'
                        : 'Select a mood to tune Miora to your state of mind.',
                    leadingIcon: Icons.mood_rounded,
                  ),

                  const SizedBox(height: 14),

                  // 4x2 Responsive Mood Grid
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: MoodItem.allMoods.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.95,
                    ),
                    itemBuilder: (context, index) {
                      final mood = MoodItem.allMoods[index];
                      final isSelected = index == _selectedMoodIndex;
                      return MoodCard(
                        mood: mood,
                        isSelected: isSelected,
                        onTap: () {
                          setState(() {
                            _selectedMoodIndex = index;
                            _showDetailsForm = true;
                          });
                        },
                      );
                    },
                  ),

                  const SizedBox(height: 14),

                  // Dynamic Supportive Message Banner & Check-in Action
                  MioraCard(
                    isGlass: true,
                    backgroundColor: (isDark ? selectedMood.bgDark : selectedMood.bgLight)
                        .withValues(alpha: 0.85),
                    borderColor: selectedMood.color.withValues(alpha: 0.4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Text(
                              selectedMood.emoji,
                              style: const TextStyle(fontSize: 24),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    selectedMood.label,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: selectedMood.color,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    selectedMood.supportiveMessage,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w500,
                                      color: isDark
                                          ? AppColors.darkTextPrimary
                                          : AppColors.lightTextPrimary,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),

                        if (_showDetailsForm) ...[
                          const SizedBox(height: 16),
                          Divider(
                            height: 1,
                            color: selectedMood.color.withValues(alpha: 0.2),
                          ),
                          const SizedBox(height: 14),

                          // Emotion Tags Selection
                          Text(
                            'Select emotion tags (optional):',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: currentTagSuggestions.map((tag) {
                              final isTagSelected = _selectedTags.contains(tag);
                              return FilterChip(
                                label: Text(tag),
                                selected: isTagSelected,
                                onSelected: (selected) {
                                  setState(() {
                                    if (selected) {
                                      _selectedTags.add(tag);
                                    } else {
                                      _selectedTags.remove(tag);
                                    }
                                  });
                                },
                                selectedColor: selectedMood.color.withValues(alpha: 0.25),
                                checkmarkColor: selectedMood.color,
                                labelStyle: TextStyle(
                                  color: isTagSelected
                                      ? selectedMood.color
                                      : (isDark
                                          ? AppColors.darkTextSecondary
                                          : AppColors.lightTextSecondary),
                                  fontWeight: isTagSelected ? FontWeight.w700 : FontWeight.w500,
                                  fontSize: 12,
                                ),
                              );
                            }).toList(),
                          ),

                          const SizedBox(height: 16),

                          // Optional Reflection Note
                          Text(
                            'Add a gentle note (optional):',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _noteController,
                            maxLines: 3,
                            decoration: InputDecoration(
                              hintText: 'What is contributing to this feeling right now?',
                              hintStyle: TextStyle(
                                fontSize: 13,
                                color: isDark
                                    ? AppColors.darkTextTertiary
                                    : AppColors.lightTextTertiary,
                              ),
                              filled: true,
                              fillColor: isDark
                                  ? AppColors.darkSurface.withValues(alpha: 0.6)
                                  : Colors.white.withValues(alpha: 0.7),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: BorderSide(
                                  color: selectedMood.color.withValues(alpha: 0.2),
                                ),
                              ),
                            ),
                          ),
                        ],

                        const SizedBox(height: 16),

                        // Action Buttons Row
                        Row(
                          children: [
                            TextButton.icon(
                              onPressed: () {
                                setState(() {
                                  _showDetailsForm = !_showDetailsForm;
                                });
                              },
                              icon: Icon(
                                _showDetailsForm ? Icons.expand_less_rounded : Icons.add_comment_outlined,
                                size: 18,
                              ),
                              label: Text(_showDetailsForm ? 'Hide Details' : 'Add Note & Tags'),
                            ),
                            const Spacer(),
                            ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: selectedMood.color,
                                foregroundColor: Colors.white,
                                minimumSize: const Size(130, 44),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: _isSavingMood ? null : _saveMoodCheckIn,
                              child: _isSavingMood
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(_todayMood != null ? 'Update Mood' : 'Save Check-in'),
                                        const SizedBox(width: 6),
                                        const Icon(Icons.check_rounded, size: 18),
                                      ],
                                    ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ==========================================
                  // 3. TODAY'S REFLECTION & WEEKLY SUMMARY
                  // ==========================================
                  MioraCard(
                    isGlass: true,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.insights_rounded,
                              size: 20,
                              color: isDark
                                  ? AppColors.darkSecondary
                                  : AppColors.lightSecondary,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Weekly Emotional Reflection',
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _reflectionSummary,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // ==========================================
                  // 4. MAIN HERO CTA: TALK TO MIORA
                  // ==========================================
                  MioraCard(
                    isGlass: true,
                    backgroundColor: isDark
                        ? AppColors.darkPrimaryContainer.withValues(alpha: 0.6)
                        : AppColors.lightPrimaryContainer.withValues(alpha: 0.8),
                    borderColor: isDark
                        ? AppColors.darkPrimary.withValues(alpha: 0.4)
                        : AppColors.lightPrimary.withValues(alpha: 0.4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? AppColors.darkPrimary
                                    : AppColors.lightPrimary,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.chat_bubble_rounded,
                                size: 20,
                                color: isDark
                                    ? const Color(0xFF0D241C)
                                    : Colors.white,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Talk to Miora',
                                  style: theme.textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 18,
                                  ),
                                ),
                                Text(
                                  'Someone to talk to',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Whatever is on your mind — quiet thoughts, messy feelings, or heavy days — I am here to listen without judgment.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: isDark
                                ? AppColors.darkTextPrimary
                                : AppColors.lightTextPrimary,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 18),
                        MioraButton(
                          label: 'Start Private Chat',
                          icon: Icons.arrow_forward_rounded,
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const ChatScreen(),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 26),

                  // ==========================================
                  // 5. SANCTUARY SPACES (6 HUBS)
                  // ==========================================
                  const SectionHeader(
                    title: 'Sanctuary Spaces',
                    subtitle: 'Peaceful spaces for reflection, writing, and support.',
                  ),

                  const SizedBox(height: 14),

                  GridView.count(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.35,
                    children: [
                      // 1. Talk to Miora
                      QuickActionCard(
                        title: 'Talk to Miora',
                        subtitle: 'Someone to talk to',
                        icon: Icons.chat_outlined,
                        iconColor: AppColors.lightPrimary,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const ChatScreen()),
                          );
                        },
                      ),
                      // 2. Write in your Diary
                      QuickActionCard(
                        title: 'Write in your Diary',
                        subtitle: 'Keep your thoughts private',
                        icon: Icons.book_outlined,
                        iconColor: AppColors.moodCalm,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => const DiaryScreen()),
                          );
                        },
                      ),
                      // 3. Mood History
                      QuickActionCard(
                        title: 'Mood History',
                        subtitle: 'Notice your patterns',
                        icon: Icons.show_chart_rounded,
                        iconColor: AppColors.moodHappy,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const MoodHistoryScreen(),
                            ),
                          ).then((_) => _initData());
                        },
                      ),
                      // 4. Trusted People
                      QuickActionCard(
                        title: 'Trusted People',
                        subtitle: 'People you can reach out to',
                        icon: Icons.favorite_outline_rounded,
                        iconColor: AppColors.moodLonely,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const TrustedPeopleScreen(),
                            ),
                          );
                        },
                      ),
                      // 5. Profile
                      QuickActionCard(
                        title: 'Profile',
                        subtitle: 'Your sanctuary persona',
                        icon: Icons.person_outline_rounded,
                        iconColor: AppColors.lightSecondary,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ProfileViewScreen(
                                userProfile: widget.userProfile,
                              ),
                            ),
                          );
                        },
                      ),
                      // 6. Settings
                      QuickActionCard(
                        title: 'Settings',
                        subtitle: 'Security & options',
                        icon: Icons.settings_outlined,
                        iconColor: AppColors.lightTextSecondary,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const SettingsScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  // Privacy Reminder Footer
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 13,
                            color: isDark
                                ? AppColors.darkTextTertiary
                                : AppColors.lightTextSecondary,
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'Your thoughts and check-ins are stored privately on your device.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: isDark
                                    ? AppColors.darkTextTertiary
                                    : AppColors.lightTextSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/miora_button.dart';
import '../../core/widgets/miora_card.dart';
import '../../core/widgets/sanctuary_background.dart';
import '../../core/widgets/section_header.dart';
import '../../models/mood_entry.dart';
import '../../services/mood_service.dart';

/// MoodHistoryScreen displays the 7-day emotional trend chart,
/// logged mood timelines, emotion tags, and dynamic reflection summaries.
class MoodHistoryScreen extends StatefulWidget {
  const MoodHistoryScreen({super.key});

  @override
  State<MoodHistoryScreen> createState() => _MoodHistoryScreenState();
}

class _MoodHistoryScreenState extends State<MoodHistoryScreen> {
  MoodService? _moodService;
  List<MoodEntry> _entries = [];
  Map<DateTime, MoodEntry?> _last7Days = {};
  String _reflectionSummary = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMoodData();
  }

  Future<void> _loadMoodData() async {
    setState(() => _isLoading = true);
    final service = await MoodService.init();
    final list = await service.getMoodEntries();
    final weekMap = await service.getLast7DaysMap();
    final summary = await service.getWeeklyReflectionSummary();

    if (mounted) {
      setState(() {
        _moodService = service;
        _entries = list;
        _last7Days = weekMap;
        _reflectionSummary = summary;
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteEntry(String id) async {
    if (_moodService == null) return;
    await _moodService!.deleteMoodEntry(id);
    await _loadMoodData();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Mood entry removed.'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
    }
  }

  String _formatEntryTime(DateTime dt) {
    final now = DateTime.now();
    final isToday = dt.year == now.year && dt.month == now.month && dt.day == now.day;
    final isYesterday = dt.year == now.year && dt.month == now.month && dt.day == now.day - 1;

    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final minute = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final timeStr = '$hour:$minute $period';

    if (isToday) return 'Today, $timeStr';
    if (isYesterday) return 'Yesterday, $timeStr';

    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${months[dt.month - 1]} ${dt.day}, $timeStr';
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
          title: const Text('Mood Insights & History'),
          actions: [
            IconButton(
              tooltip: 'Refresh',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: _loadMoodData,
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
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20.0,
                      vertical: 16.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // ==========================================
                        // 1. 7-DAY VISUAL TREND CHART
                        // ==========================================
                        MioraCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Past 7 Days Rhythm',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? AppColors.darkPrimaryContainer
                                          : AppColors.lightPrimaryContainer,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Text(
                                      '${_entries.length} Total Check-ins',
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: isDark
                                            ? AppColors.darkPrimary
                                            : AppColors.lightPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),

                              const SizedBox(height: 12),

                              Text(
                                _reflectionSummary,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                  height: 1.45,
                                ),
                              ),

                              const SizedBox(height: 24),

                              // 7-day Bar Visualizer
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceAround,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: _last7Days.entries.map((entry) {
                                  final date = entry.key;
                                  final mood = entry.value;
                                  final isToday = date.day == DateTime.now().day &&
                                      date.month == DateTime.now().month &&
                                      date.year == DateTime.now().year;

                                  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                                  final dayLabel = days[date.weekday - 1];

                                  return _buildDayBar(
                                    context,
                                    dayLabel: dayLabel,
                                    mood: mood,
                                    isToday: isToday,
                                  );
                                }).toList(),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 28),

                        // ==========================================
                        // 2. RECENT MOOD TIMELINE
                        // ==========================================
                        SectionHeader(
                          title: 'Mood Timeline',
                          subtitle: 'Your personal emotional journey over time.',
                          actionLabel: _entries.isNotEmpty ? '${_entries.length} Logs' : null,
                        ),

                        const SizedBox(height: 14),

                        if (_entries.isEmpty) ...[
                          MioraCard(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.spa_outlined,
                                  size: 48,
                                  color: isDark
                                      ? AppColors.darkPrimary
                                      : AppColors.lightPrimary,
                                ),
                                const SizedBox(height: 14),
                                Text(
                                  'No mood check-ins recorded yet',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Take a gentle moment to record how you are feeling on the Home dashboard.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                    height: 1.4,
                                  ),
                                ),
                                const SizedBox(height: 18),
                                MioraButton(
                                  label: 'Check In Now',
                                  icon: Icons.check_circle_rounded,
                                  width: 180,
                                  height: 44,
                                  onPressed: () => Navigator.of(context).pop(),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _entries.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final entry = _entries[index];
                              return _buildTimelineCard(context, entry);
                            },
                          ),
                        ],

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

  Widget _buildDayBar(
    BuildContext context, {
    required String dayLabel,
    required MoodEntry? mood,
    required bool isToday,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final hasData = mood != null;
    final color = hasData
        ? mood.moodItem.color
        : (isDark ? AppColors.darkCardElevated : AppColors.lightCard);
    final emoji = hasData ? mood.moodItem.emoji : '·';

    return Column(
      children: [
        Text(
          emoji,
          style: TextStyle(
            fontSize: hasData ? 18 : 14,
            color: isDark ? AppColors.darkTextTertiary : AppColors.lightTextTertiary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: 30,
          height: hasData ? 75 : 30,
          decoration: BoxDecoration(
            color: color.withValues(alpha: hasData ? (isToday ? 0.95 : 0.75) : 0.4),
            borderRadius: BorderRadius.circular(10),
            border: isToday
                ? Border.all(
                    color: isDark ? Colors.white : AppColors.lightPrimary,
                    width: 2,
                  )
                : null,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          dayLabel,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: isToday ? FontWeight.w800 : FontWeight.w500,
            color: isToday
                ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                : (isDark
                    ? AppColors.darkTextSecondary
                    : AppColors.lightTextSecondary),
          ),
        ),
      ],
    );
  }

  Widget _buildTimelineCard(BuildContext context, MoodEntry entry) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final mood = entry.moodItem;

    return MioraCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: isDark ? mood.bgDark : mood.bgLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: mood.color.withValues(alpha: 0.4),
                  ),
                ),
                child: Center(
                  child: Text(
                    mood.emoji,
                    style: const TextStyle(fontSize: 24),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          mood.label,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: mood.color,
                          ),
                        ),
                        Text(
                          _formatEntryTime(entry.timestamp),
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontSize: 11.5,
                            color: isDark
                                ? AppColors.darkTextTertiary
                                : AppColors.lightTextTertiary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      mood.supportiveMessage,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded, size: 18),
                color: isDark ? AppColors.darkTextTertiary : AppColors.lightTextTertiary,
                tooltip: 'Delete Entry',
                onPressed: () => _deleteEntry(entry.id),
              ),
            ],
          ),

          if (entry.tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: entry.tags.map((tag) {
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: mood.color.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '#$tag',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: mood.color,
                    ),
                  ),
                );
              }).toList(),
            ),
          ],

          if (entry.note.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : AppColors.lightBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                entry.note,
                style: theme.textTheme.bodyMedium?.copyWith(
                  height: 1.45,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

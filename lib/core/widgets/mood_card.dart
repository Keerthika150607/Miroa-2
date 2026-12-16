import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Represents one of Miora's 8 emotional mood states.
class MoodItem {
  final String id;
  final String label;
  final String emoji;
  final Color color;
  final Color bgLight;
  final Color bgDark;
  final String supportiveMessage;

  const MoodItem({
    required this.id,
    required this.label,
    required this.emoji,
    required this.color,
    required this.bgLight,
    required this.bgDark,
    required this.supportiveMessage,
  });

  static const List<MoodItem> allMoods = [
    MoodItem(
      id: 'happy',
      label: 'Happy',
      emoji: '😊',
      color: AppColors.moodHappy,
      bgLight: AppColors.moodHappyBg,
      bgDark: AppColors.moodHappyBgDark,
      supportiveMessage: 'Wonderful! Savor this joy and let it warm your day.',
    ),
    MoodItem(
      id: 'calm',
      label: 'Calm',
      emoji: '😌',
      color: AppColors.moodCalm,
      bgLight: AppColors.moodCalmBg,
      bgDark: AppColors.moodCalmBgDark,
      supportiveMessage: 'Peace is precious. Enjoy this gentle, grounded moment.',
    ),
    MoodItem(
      id: 'okay',
      label: 'Okay',
      emoji: '🙂',
      color: AppColors.moodOkay,
      bgLight: AppColors.moodOkayBg,
      bgDark: AppColors.moodOkayBgDark,
      supportiveMessage: 'Being steady and okay is more than enough today.',
    ),
    MoodItem(
      id: 'bored',
      label: 'Bored',
      emoji: '😐',
      color: AppColors.moodBored,
      bgLight: AppColors.moodBoredBg,
      bgDark: AppColors.moodBoredBgDark,
      supportiveMessage: 'A quiet pause. Maybe explore a favorite hobby or topic?',
    ),
    MoodItem(
      id: 'lonely',
      label: 'Lonely',
      emoji: '🥺',
      color: AppColors.moodLonely,
      bgLight: AppColors.moodLonelyBg,
      bgDark: AppColors.moodLonelyBgDark,
      supportiveMessage: "You are not alone. Miora is here whenever you'd like to talk.",
    ),
    MoodItem(
      id: 'anxious',
      label: 'Anxious',
      emoji: '😟',
      color: AppColors.moodAnxious,
      bgLight: AppColors.moodAnxiousBg,
      bgDark: AppColors.moodAnxiousBgDark,
      supportiveMessage: 'Take a slow, deep breath. One moment at a time.',
    ),
    MoodItem(
      id: 'sad',
      label: 'Sad',
      emoji: '😔',
      color: AppColors.moodSad,
      bgLight: AppColors.moodSadBg,
      bgDark: AppColors.moodSadBgDark,
      supportiveMessage: 'It is okay to feel sad. Be gentle with your heart today.',
    ),
    MoodItem(
      id: 'angry',
      label: 'Angry',
      emoji: '😠',
      color: AppColors.moodAngry,
      bgLight: AppColors.moodAngryBg,
      bgDark: AppColors.moodAngryBgDark,
      supportiveMessage: 'Your frustration is valid. Take space to untangle your feelings.',
    ),
  ];
}

/// MoodCard renders an interactive, emotion-tinted chip/card for mood check-ins.
class MoodCard extends StatelessWidget {
  final MoodItem mood;
  final bool isSelected;
  final VoidCallback onTap;

  const MoodCard({
    super.key,
    required this.mood,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final bgColor = isSelected
        ? (isDark ? mood.bgDark : mood.bgLight)
        : (isDark ? AppColors.darkCard : Colors.white);

    final borderColor = isSelected
        ? mood.color
        : (isDark
            ? AppColors.darkBorder.withValues(alpha: 0.6)
            : AppColors.lightBorder.withValues(alpha: 0.8));

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: borderColor,
          width: isSelected ? 2.0 : 1.2,
        ),
        boxShadow: isSelected
            ? [
                BoxShadow(
                  color: mood.color.withValues(alpha: 0.22),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.1 : 0.02),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  mood.emoji,
                  style: const TextStyle(fontSize: 28),
                ),
                const SizedBox(height: 6),
                Text(
                  mood.label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                    color: isSelected
                        ? (isDark ? AppColors.darkTextPrimary : mood.color)
                        : (isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

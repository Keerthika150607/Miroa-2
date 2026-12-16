import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/mood_card.dart';
import '../../models/chat_conversation.dart';

/// PostChatReflectionDialog gives users a gentle, optional space to check in with their feelings
/// and record takeaways after a conversation with Miora.
class PostChatReflectionDialog extends StatefulWidget {
  final String conversationId;
  final String? initialMoodId;

  const PostChatReflectionDialog({
    super.key,
    required this.conversationId,
    this.initialMoodId,
  });

  static Future<ChatReflection?> show(
    BuildContext context, {
    required String conversationId,
    String? initialMoodId,
  }) {
    return showModalBottomSheet<ChatReflection>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => PostChatReflectionDialog(
        conversationId: conversationId,
        initialMoodId: initialMoodId,
      ),
    );
  }

  @override
  State<PostChatReflectionDialog> createState() =>
      _PostChatReflectionDialogState();
}

class _PostChatReflectionDialogState extends State<PostChatReflectionDialog> {
  late String _selectedMood;
  final TextEditingController _whatHelpedController = TextEditingController();
  final TextEditingController _toRememberController = TextEditingController();
  final TextEditingController _noteController = TextEditingController();

  final List<String> _quickHelpedChips = [
    'Gentle breathing',
    'Venting safely',
    'Feeling heard',
    'Grounding thoughts',
    'Perspective shift',
    'Quiet reassurance',
  ];

  @override
  void initState() {
    super.initState();
    _selectedMood = widget.initialMoodId ?? 'calm';
  }

  @override
  void dispose() {
    _whatHelpedController.dispose();
    _toRememberController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _onSave() {
    final reflection = ChatReflection(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      conversationId: widget.conversationId,
      timestamp: DateTime.now(),
      moodAfter: _selectedMood,
      whatHelped: _whatHelpedController.text.trim(),
      toRemember: _toRememberController.text.trim(),
      note: _noteController.text.trim(),
    );
    Navigator.of(context).pop(reflection);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.lightSurface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(
            color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            width: 1.5,
          ),
        ),
      ),
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 20,
        bottom: bottomInset + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: isDark
                      ? AppColors.darkTextTertiary.withValues(alpha: 0.4)
                      : AppColors.lightBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Header
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: isDark
                        ? AppColors.darkPrimaryContainer
                        : AppColors.lightPrimaryContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.spa_rounded,
                    size: 20,
                    color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gentle Reflection',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        'Take a breath. How are you feeling now?',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // 1. Mood selector (4x2 small chips)
            Text(
              'How do you feel now?',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
              ),
            ),
            const SizedBox(height: 10),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MoodItem.allMoods.map((mood) {
                final isSelected = _selectedMood == mood.id;
                return ChoiceChip(
                  label: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(mood.emoji, style: const TextStyle(fontSize: 14)),
                      const SizedBox(width: 6),
                      Text(mood.label),
                    ],
                  ),
                  selected: isSelected,
                  selectedColor: mood.color.withValues(alpha: 0.25),
                  side: BorderSide(
                    color: isSelected
                        ? mood.color
                        : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                  ),
                  labelStyle: TextStyle(
                    fontSize: 12,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? (isDark ? AppColors.darkTextPrimary : mood.color)
                        : null,
                  ),
                  onSelected: (val) {
                    if (val) {
                      setState(() => _selectedMood = mood.id);
                    }
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 20),

            // 2. What helped
            Text(
              'What helped during our conversation? (optional)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
              ),
            ),
            const SizedBox(height: 8),

            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _quickHelpedChips.map((chip) {
                return ActionChip(
                  label: Text(chip, style: const TextStyle(fontSize: 11.5)),
                  onPressed: () {
                    final current = _whatHelpedController.text;
                    if (current.isEmpty) {
                      _whatHelpedController.text = chip;
                    } else if (!current.contains(chip)) {
                      _whatHelpedController.text = '$current, $chip';
                    }
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 8),

            TextField(
              controller: _whatHelpedController,
              decoration: const InputDecoration(
                hintText: 'e.g. Taking time to slow down and breathe',
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),

            const SizedBox(height: 16),

            // 3. What to remember
            Text(
              'What would you like to remember? (optional)',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _toRememberController,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'e.g. I do not have to solve everything today',
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),

            const SizedBox(height: 24),

            // Actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text('Skip'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: ElevatedButton(
                    onPressed: _onSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark
                          ? AppColors.darkPrimary
                          : AppColors.lightPrimary,
                      foregroundColor: isDark
                          ? const Color(0xFF0D241C)
                          : Colors.white,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('Save Reflection'),
                        SizedBox(width: 6),
                        Icon(Icons.check_rounded, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

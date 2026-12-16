import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/diary_background.dart';
import '../../core/widgets/miora_button.dart';
import '../../core/widgets/miora_card.dart';
import '../../core/widgets/mood_card.dart';
import '../../models/diary_entry.dart';
import '../../models/diary_settings.dart';
import '../../services/diary_service.dart';
import 'diary_customization_sheet.dart';

/// DiaryEntryEditScreen provides a paper-like, intimate journal writing experience.
/// Implements date association, optional title, large journal paper writing area,
/// mood selector, hashtag support, typography customization, and local persistence.
/// Fully adaptive with crystal-clear visibility in both Dark and Light modes.
class DiaryEntryEditScreen extends StatefulWidget {
  final DiaryEntry? existingEntry;
  final DateTime? initialDate;
  final String? initialMoodId;
  final DiarySettings? diarySettings;

  const DiaryEntryEditScreen({
    super.key,
    this.existingEntry,
    this.initialDate,
    this.initialMoodId,
    this.diarySettings,
  });

  @override
  State<DiaryEntryEditScreen> createState() => _DiaryEntryEditScreenState();
}

class _DiaryEntryEditScreenState extends State<DiaryEntryEditScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _bodyController = TextEditingController();
  final TextEditingController _newTagController = TextEditingController();

  late DateTime _selectedDate;
  String? _selectedMoodId;
  final List<String> _tags = [];
  late DiarySettings _settings;
  bool _isSaving = false;

  final List<String> _defaultSuggestedTags = [
    'today',
    'friends',
    'college',
    'gratitude',
    'reflection',
    'peace',
    'work',
    'family',
  ];

  @override
  void initState() {
    super.initState();
    _settings = widget.diarySettings ?? const DiarySettings();

    final entry = widget.existingEntry;
    if (entry != null) {
      _titleController.text = entry.title;
      _bodyController.text = entry.body;
      _selectedDate = entry.date;
      _selectedMoodId = entry.moodId;
      _tags.addAll(entry.tags);
      _settings = _settings.copyWith(
        fontFamily: entry.fontFamily,
      );
    } else {
      _selectedDate = widget.initialDate ?? DateTime.now();
      _selectedMoodId = widget.initialMoodId;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _bodyController.dispose();
    _newTagController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      });
    }
  }

  void _addTag(String tag) {
    final clean = tag.trim().replaceAll('#', '');
    if (clean.isNotEmpty && !_tags.contains(clean)) {
      setState(() {
        _tags.add(clean);
        _newTagController.clear();
      });
    }
  }

  void _removeTag(String tag) {
    setState(() {
      _tags.remove(tag);
    });
  }

  Future<void> _openCustomizationSheet() async {
    final updated = await showModalBottomSheet<DiarySettings>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DiaryCustomizationSheet(initialSettings: _settings),
    );

    if (updated != null) {
      final service = await DiaryService.init();
      await service.saveDiarySettings(updated);
      setState(() {
        _settings = updated;
      });
    }
  }

  Future<void> _saveEntry() async {
    final bodyText = _bodyController.text.trim();
    if (bodyText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please write a few words for your journal entry.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final service = await DiaryService.init();
      final now = DateTime.now();

      final newEntry = DiaryEntry(
        id: widget.existingEntry?.id ?? now.millisecondsSinceEpoch.toString(),
        title: _titleController.text.trim(),
        body: bodyText,
        date: _selectedDate,
        moodId: _selectedMoodId,
        tags: _tags,
        themeStyle: _settings.defaultThemeStyle,
        fontFamily: _settings.fontFamily,
        createdAt: widget.existingEntry?.createdAt ?? now,
        updatedAt: now,
      );

      await service.saveEntry(newEntry);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Diary entry safely saved.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save entry: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  String _formatDate(DateTime dt) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // High-contrast adaptive color tokens for reading and writing
    final textColor = isDark ? const Color(0xFFE8F5EE) : const Color(0xFF2B231B);
    final subtitleColor = isDark ? const Color(0xFF9EB5A7) : const Color(0xFF6B5A4B);
    final hintColor = isDark ? const Color(0xFF86A393) : const Color(0xFFA89481);
    final cardBgColor = isDark ? const Color(0xFF182620).withValues(alpha: 0.94) : Colors.white.withValues(alpha: 0.94);
    final cardBorderColor = isDark ? const Color(0xFF2F4538) : const Color(0xFFDACBB7);
    final dividerColor = isDark ? const Color(0xFF283D31) : const Color(0xFFEADBCE);
    final chipBgColor = isDark ? const Color(0xFF22352B) : const Color(0xFFF2EAE0);
    final accentPrimary = isDark ? AppColors.darkPrimary : const Color(0xFF8B5E3C);
    final cursorColor = isDark ? AppColors.darkPrimary : const Color(0xFF8B5E3C);

    final journalStyle = _settings.getJournalTextStyle(color: textColor);

    return DiaryBackground(
      settings: _settings,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded, color: textColor),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            widget.existingEntry == null ? 'Write Entry' : 'Edit Entry',
            style: GoogleFonts.cinzel(
              fontWeight: FontWeight.w700,
              fontSize: 18,
              color: textColor,
            ),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              icon: Icon(Icons.palette_outlined, color: textColor),
              tooltip: 'Customize Typography',
              onPressed: _openCustomizationSheet,
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: TextButton(
                onPressed: _isSaving ? null : _saveEntry,
                child: _isSaving
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: accentPrimary,
                        ),
                      )
                    : Text(
                        'Save',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: accentPrimary,
                        ),
                      ),
              ),
            ),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12.0),
                children: [
                  // DATE CHIP & PICKER
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: _pickDate,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF1B2822).withValues(alpha: 0.90)
                                : Colors.white.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: cardBorderColor),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.calendar_today_rounded, size: 16, color: accentPrimary),
                              const SizedBox(width: 8),
                              Text(
                                _formatDate(_selectedDate),
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: textColor,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.arrow_drop_down, size: 18, color: subtitleColor),
                            ],
                          ),
                        ),
                      ),
                      if (_selectedMoodId != null)
                        Chip(
                          avatar: Text(
                            MoodItem.allMoods
                                .firstWhere(
                                  (m) => m.id == _selectedMoodId,
                                  orElse: () => MoodItem.allMoods[1],
                                )
                                .emoji,
                          ),
                          label: Text(
                            MoodItem.allMoods
                                .firstWhere(
                                  (m) => m.id == _selectedMoodId,
                                  orElse: () => MoodItem.allMoods[1],
                                )
                                .label,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: textColor,
                            ),
                          ),
                          backgroundColor: isDark
                              ? const Color(0xFF1B2822).withValues(alpha: 0.90)
                              : Colors.white.withValues(alpha: 0.88),
                          side: BorderSide(color: cardBorderColor),
                        ),
                    ],
                  ),

                  const SizedBox(height: 14),

                  // REAL PAPER WRITING CARD
                  MioraCard(
                    borderRadius: 22,
                    backgroundColor: cardBgColor,
                    borderColor: cardBorderColor,
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title Input
                        TextField(
                          controller: _titleController,
                          cursorColor: cursorColor,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                          ),
                          decoration: InputDecoration(
                            filled: false,
                            fillColor: Colors.transparent,
                            hintText: 'Title (optional)',
                            hintStyle: GoogleFonts.plusJakartaSans(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                              color: hintColor,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                        Divider(color: dividerColor, height: 20),

                        // Large Journal Text Area
                        TextField(
                          controller: _bodyController,
                          maxLines: null,
                          minLines: 12,
                          keyboardType: TextInputType.multiline,
                          cursorColor: cursorColor,
                          style: journalStyle,
                          decoration: InputDecoration(
                            filled: false,
                            fillColor: Colors.transparent,
                            hintText: 'Today...\nWrite your thoughts, feelings, and memories freely here.',
                            hintStyle: _settings.getJournalTextStyle(
                              color: hintColor,
                            ),
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 18),

                  // MOOD SELECTOR CAROUSEL
                  Text(
                    'Mood during this moment',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: MoodItem.allMoods.map((mood) {
                        final isSelected = _selectedMoodId == mood.id;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: ChoiceChip(
                            avatar: Text(mood.emoji, style: const TextStyle(fontSize: 16)),
                            label: Text(mood.label),
                            selected: isSelected,
                            onSelected: (selected) {
                              setState(() {
                                _selectedMoodId = selected ? mood.id : null;
                              });
                            },
                            selectedColor: accentPrimary,
                            backgroundColor: isDark
                                ? const Color(0xFF1B2822).withValues(alpha: 0.85)
                                : Colors.white.withValues(alpha: 0.85),
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? (isDark ? const Color(0xFF0F261E) : Colors.white)
                                  : textColor,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                              fontSize: 12.5,
                            ),
                            side: BorderSide(
                              color: isSelected ? accentPrimary : cardBorderColor,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),

                  const SizedBox(height: 18),

                  // TAGS SECTION
                  Text(
                    'Tags',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Active Tags Chips
                  if (_tags.isNotEmpty) ...[
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: _tags.map((tag) {
                        return Chip(
                          label: Text('#$tag'),
                          onDeleted: () => _removeTag(tag),
                          deleteIcon: Icon(Icons.close, size: 14, color: textColor),
                          backgroundColor: chipBgColor,
                          side: BorderSide(color: cardBorderColor),
                          labelStyle: TextStyle(
                            fontSize: 12,
                            color: textColor,
                            fontWeight: FontWeight.w600,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 8),
                  ],

                  // Suggested Tag Quick Chips
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: _defaultSuggestedTags
                        .where((t) => !_tags.contains(t))
                        .map((suggested) {
                      return ActionChip(
                        label: Text('#$suggested'),
                        onPressed: () => _addTag(suggested),
                        backgroundColor: isDark
                            ? const Color(0xFF17241E).withValues(alpha: 0.80)
                            : Colors.white.withValues(alpha: 0.70),
                        side: BorderSide(color: cardBorderColor),
                        labelStyle: TextStyle(
                          fontSize: 11.5,
                          color: subtitleColor,
                          fontWeight: FontWeight.w500,
                        ),
                      );
                    }).toList(),
                  ),

                  const SizedBox(height: 10),

                  // Add Custom Tag Input
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _newTagController,
                          cursorColor: cursorColor,
                          style: TextStyle(
                            fontSize: 13.5,
                            color: textColor,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Add custom tag...',
                            hintStyle: TextStyle(fontSize: 13, color: hintColor),
                            prefixText: '# ',
                            prefixStyle: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: accentPrimary,
                            ),
                            filled: true,
                            fillColor: isDark
                                ? const Color(0xFF1B2822).withValues(alpha: 0.90)
                                : Colors.white.withValues(alpha: 0.88),
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: cardBorderColor),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: cardBorderColor),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                              borderSide: BorderSide(color: accentPrimary, width: 1.5),
                            ),
                          ),
                          onSubmitted: _addTag,
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accentPrimary,
                          foregroundColor: isDark ? const Color(0xFF0F261E) : Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        ),
                        onPressed: () => _addTag(_newTagController.text),
                        child: const Text('Add', style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // SAVE BUTTON
                  MioraButton(
                    label: 'Save Entry',
                    icon: Icons.check_circle_outline_rounded,
                    isLoading: _isSaving,
                    customColor: accentPrimary,
                    onPressed: _saveEntry,
                  ),

                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/diary_background.dart';
import '../../core/widgets/miora_card.dart';
import '../../models/diary_entry.dart';
import '../../models/diary_settings.dart';
import '../../services/diary_service.dart';
import 'diary_entry_edit_screen.dart';

/// DiaryEntryDetailScreen displays a full journal entry in its authentic paper setting
/// with mood badge, formatted date, tags, and actions to edit or delete.
/// Fully adaptive with clear visibility in both Dark and Light modes.
class DiaryEntryDetailScreen extends StatefulWidget {
  final String? entryId;
  final DiaryEntry? entry;
  final DiarySettings? diarySettings;

  const DiaryEntryDetailScreen({
    super.key,
    this.entryId,
    this.entry,
    this.diarySettings,
  });

  @override
  State<DiaryEntryDetailScreen> createState() => _DiaryEntryDetailScreenState();
}

class _DiaryEntryDetailScreenState extends State<DiaryEntryDetailScreen> {
  DiaryEntry? _entry;
  late DiarySettings _settings;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _settings = widget.diarySettings ?? const DiarySettings();
    if (widget.entry != null) {
      _entry = widget.entry;
      _isLoading = false;
    } else if (widget.entryId != null) {
      _loadEntry(widget.entryId!);
    }
  }

  Future<void> _loadEntry(String id) async {
    setState(() => _isLoading = true);
    final service = await DiaryService.init();
    final entry = await service.getEntryById(id);
    final settings = await service.getDiarySettings();
    if (mounted) {
      setState(() {
        _entry = entry;
        _settings = widget.diarySettings ?? settings;
        _isLoading = false;
      });
    }
  }

  Future<void> _deleteEntry() async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Diary Entry?'),
        content: const Text(
          'Are you sure you want to delete this reflection? This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (shouldDelete == true && _entry != null) {
      final service = await DiaryService.init();
      await service.deleteEntry(_entry!.id);
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    }
  }

  Future<void> _editEntry() async {
    if (_entry == null) return;
    final updated = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DiaryEntryEditScreen(
          existingEntry: _entry,
          diarySettings: _settings,
        ),
      ),
    );

    if (updated == true) {
      _loadEntry(_entry!.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final textColor = isDark ? const Color(0xFFE8F5EE) : const Color(0xFF2B231B);
    final subtitleColor = isDark ? const Color(0xFF9EB5A7) : const Color(0xFF6B5A4B);
    final cardBgColor = isDark ? const Color(0xFF182620).withValues(alpha: 0.94) : Colors.white.withValues(alpha: 0.92);
    final cardBorderColor = isDark ? const Color(0xFF2F4538) : const Color(0xFFDACBB7);
    final dividerColor = isDark ? const Color(0xFF283D31) : const Color(0xFFEADBCE);
    final tagBgColor = isDark ? const Color(0xFF22352B) : const Color(0xFFF2EAE0);
    final accentPrimary = isDark ? AppColors.darkPrimary : const Color(0xFF8B5E3C);

    if (_isLoading || _entry == null) {
      return DiaryBackground(
        settings: _settings,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: Center(child: CircularProgressIndicator(color: accentPrimary)),
        ),
      );
    }

    final entry = _entry!;
    final mood = entry.moodItem;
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
            onPressed: () => Navigator.of(context).pop(true),
          ),
          title: Text(
            entry.formattedDate,
            style: GoogleFonts.cinzel(
              fontWeight: FontWeight.w700,
              fontSize: 16.5,
              color: textColor,
            ),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              tooltip: 'Edit Entry',
              icon: Icon(Icons.edit_outlined, color: textColor),
              onPressed: _editEntry,
            ),
            IconButton(
              tooltip: 'Delete Entry',
              icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFE05252)),
              onPressed: _deleteEntry,
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Mood banner if attached
                    if (mood != null) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1B2822).withValues(alpha: 0.90)
                              : Colors.white.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: cardBorderColor),
                        ),
                        child: Row(
                          children: [
                            Text(mood.emoji, style: const TextStyle(fontSize: 22)),
                            const SizedBox(width: 10),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Felt ${mood.label}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: isDark ? AppColors.darkPrimary : mood.color,
                                  ),
                                ),
                                Text(
                                  mood.supportiveMessage,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: subtitleColor,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Real Paper Reading Card
                    MioraCard(
                      borderRadius: 22,
                      backgroundColor: cardBgColor,
                      borderColor: cardBorderColor,
                      padding: const EdgeInsets.all(22),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (entry.title.isNotEmpty) ...[
                            Text(
                              entry.title,
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w800,
                                fontSize: 20,
                                color: textColor,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Divider(color: dividerColor),
                            const SizedBox(height: 12),
                          ],
                          Text(
                            entry.body,
                            style: journalStyle,
                          ),
                          if (entry.tags.isNotEmpty) ...[
                            const SizedBox(height: 20),
                            Divider(color: dividerColor),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: entry.tags.map((tag) {
                                return Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: tagBgColor,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: cardBorderColor),
                                  ),
                                  child: Text(
                                    tag.startsWith('#') ? tag : '#$tag',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: textColor,
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 32),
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

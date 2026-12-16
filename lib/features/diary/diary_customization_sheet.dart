import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/miora_button.dart';
import '../../core/widgets/miora_card.dart';
import '../../models/diary_settings.dart';
import '../../services/diary_service.dart';
import '../../services/reminder_service.dart';

/// DiaryCustomizationSheet lets users personalize their private journal
/// with custom backgrounds (including Gallery image selection), typography styles,
/// font size, line spacing, and daily reflection reminder notifications.
/// Adaptive for both Dark and Light modes.
class DiaryCustomizationSheet extends StatefulWidget {
  final DiarySettings? initialSettings;

  const DiaryCustomizationSheet({super.key, this.initialSettings});

  static Future<DiarySettings?> show(BuildContext context) {
    return showModalBottomSheet<DiarySettings>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const DiaryCustomizationSheet(),
    );
  }

  @override
  State<DiaryCustomizationSheet> createState() => _DiaryCustomizationSheetState();
}

class _DiaryCustomizationSheetState extends State<DiaryCustomizationSheet> {
  DiaryService? _diaryService;
  ReminderService? _reminderService;
  late DiarySettings _settings;
  bool _isLoading = true;

  final ImagePicker _imagePicker = ImagePicker();

  @override
  void initState() {
    super.initState();
    _settings = widget.initialSettings ?? const DiarySettings();
    _loadServices();
  }

  Future<void> _loadServices() async {
    final diaryService = await DiaryService.init();
    final reminderService = await ReminderService.init();
    final savedSettings = await diaryService.getDiarySettings();

    if (mounted) {
      setState(() {
        _diaryService = diaryService;
        _reminderService = reminderService;
        _settings = widget.initialSettings ?? savedSettings;
        _isLoading = false;
      });
    }
  }

  Future<void> _pickGalleryImage() async {
    try {
      final XFile? pickedFile = await _imagePicker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (pickedFile != null && mounted) {
        setState(() {
          _settings = _settings.copyWith(
            backgroundType: 'gallery',
            backgroundValue: pickedFile.path,
          );
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open image from gallery: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _pickReminderTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: _settings.reminderHour,
        minute: _settings.reminderMinute,
      ),
    );

    if (picked != null && mounted) {
      if (_reminderService != null) {
        await _reminderService!.scheduleDailyReminder(picked);
      }
      setState(() {
        _settings = _settings.copyWith(
          reminderHour: picked.hour,
          reminderMinute: picked.minute,
          remindersEnabled: true,
        );
      });
    }
  }

  Future<void> _saveAndClose() async {
    if (_diaryService != null) {
      await _diaryService!.saveDiarySettings(_settings);
    }
    if (mounted) {
      Navigator.of(context).pop(_settings);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final sheetBgColor = isDark ? const Color(0xFF14211B) : const Color(0xFFF9F5EE);
    final textColor = isDark ? const Color(0xFFE8F5EE) : const Color(0xFF2B231B);
    final subtitleColor = isDark ? const Color(0xFF9EB5A7) : const Color(0xFF6B5A4B);
    final dividerColor = isDark ? const Color(0xFF283D31) : const Color(0xFFEADBCE);
    final cardBgColor = isDark ? const Color(0xFF1B2922).withValues(alpha: 0.95) : Colors.white.withValues(alpha: 0.95);
    final cardBorderColor = isDark ? const Color(0xFF2F4538) : const Color(0xFFDACBB7);
    final accentPrimary = isDark ? AppColors.darkPrimary : const Color(0xFF8B5E3C);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: sheetBgColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
      child: _isLoading
          ? Center(child: CircularProgressIndicator(color: accentPrimary))
          : Column(
              children: [
                // Drag handle
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF334A3D) : const Color(0xFFD4C5B0),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Customize Journal',
                      style: GoogleFonts.cinzel(
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        color: textColor,
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close, color: textColor),
                      onPressed: () => Navigator.of(context).pop(_settings),
                    ),
                  ],
                ),
                Divider(color: dividerColor),

                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.only(top: 8, bottom: 20),
                    children: [
                      // 1. LIVE TYPOGRAPHY PREVIEW CARD
                      _buildPreviewCard(isDark, textColor, subtitleColor, cardBgColor, cardBorderColor, accentPrimary),

                      const SizedBox(height: 20),

                      // 2. FONT STYLES
                      _buildSectionTitle('Font Style', textColor),
                      const SizedBox(height: 8),
                      _buildFontFamilySelector(isDark, textColor, cardBorderColor, accentPrimary),

                      const SizedBox(height: 20),

                      // 3. TEXT SIZE & LINE SPACING
                      _buildSectionTitle('Typography Scale & Spacing', textColor),
                      const SizedBox(height: 10),
                      _buildTextSizeSelector(isDark, textColor, subtitleColor, cardBorderColor, accentPrimary),
                      const SizedBox(height: 12),
                      _buildLineSpacingSelector(isDark, textColor, subtitleColor, cardBorderColor, accentPrimary),

                      const SizedBox(height: 24),

                      // 4. DIARY BACKGROUNDS
                      _buildSectionTitle('Journal Background', textColor),
                      const SizedBox(height: 10),
                      _buildBackgroundOptions(isDark, textColor, subtitleColor, cardBorderColor, accentPrimary),

                      const SizedBox(height: 24),

                      // 5. DAILY REFLECTION REMINDER
                      _buildSectionTitle('Daily Reflection Reminder', textColor),
                      const SizedBox(height: 8),
                      _buildReminderCard(isDark, textColor, subtitleColor, cardBgColor, cardBorderColor, accentPrimary),

                      const SizedBox(height: 28),

                      // SAVE BUTTON
                      MioraButton(
                        label: 'Apply Preferences',
                        icon: Icons.check,
                        customColor: accentPrimary,
                        onPressed: _saveAndClose,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildSectionTitle(String title, Color textColor) {
    return Text(
      title,
      style: GoogleFonts.plusJakartaSans(
        fontWeight: FontWeight.w700,
        fontSize: 14.5,
        color: textColor,
      ),
    );
  }

  Widget _buildPreviewCard(bool isDark, Color textColor, Color subtitleColor, Color cardBg, Color cardBorder, Color accent) {
    final style = _settings.getJournalTextStyle(color: textColor);

    return MioraCard(
      borderRadius: 18,
      backgroundColor: cardBg,
      borderColor: cardBorder,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.menu_book_rounded, size: 16, color: accent),
              const SizedBox(width: 8),
              Text(
                'Live Journal Preview',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                  color: subtitleColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            '"The quiet pages hold every whispered dream, every gentle hope, and every moment of rest."',
            style: style,
          ),
        ],
      ),
    );
  }

  Widget _buildFontFamilySelector(bool isDark, Color textColor, Color cardBorder, Color accent) {
    final options = [
      {'id': 'handwritten', 'name': 'Handwritten', 'subtitle': 'Cozy & personal'},
      {'id': 'serif', 'name': 'Serif', 'subtitle': 'Classic & timeless'},
      {'id': 'clean', 'name': 'Clean', 'subtitle': 'Modern & minimal'},
      {'id': 'typewriter', 'name': 'Typewriter', 'subtitle': 'Vintage & storied'},
      {'id': 'rounded', 'name': 'Soft Rounded', 'subtitle': 'Gentle & warm'},
    ];

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((opt) {
        final isSelected = _settings.fontFamily == opt['id'];
        return ChoiceChip(
          label: Text(opt['name'] as String),
          selected: isSelected,
          selectedColor: accent,
          backgroundColor: isDark ? const Color(0xFF1B2822) : Colors.white,
          side: BorderSide(
            color: isSelected ? accent : cardBorder,
          ),
          labelStyle: TextStyle(
            color: isSelected
                ? (isDark ? const Color(0xFF0F261E) : Colors.white)
                : textColor,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 13,
          ),
          onSelected: (val) {
            if (val) {
              setState(() {
                _settings = _settings.copyWith(fontFamily: opt['id']);
              });
            }
          },
        );
      }).toList(),
    );
  }

  Widget _buildTextSizeSelector(bool isDark, Color textColor, Color subtitleColor, Color cardBorder, Color accent) {
    final sizes = [
      {'id': 'small', 'label': 'Small (14pt)'},
      {'id': 'medium', 'label': 'Medium (16.5pt)'},
      {'id': 'large', 'label': 'Large (19pt)'},
      {'id': 'xlarge', 'label': 'Extra Large (22pt)'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Text Size',
          style: TextStyle(fontSize: 12.5, color: subtitleColor, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: sizes.map((s) {
            final isSelected = _settings.fontSize == s['id'];
            return ChoiceChip(
              label: Text(s['label'] as String),
              selected: isSelected,
              selectedColor: accent,
              backgroundColor: isDark ? const Color(0xFF1B2822) : Colors.white,
              side: BorderSide(
                color: isSelected ? accent : cardBorder,
              ),
              labelStyle: TextStyle(
                color: isSelected
                    ? (isDark ? const Color(0xFF0F261E) : Colors.white)
                    : textColor,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
              onSelected: (val) {
                if (val) {
                  setState(() {
                    _settings = _settings.copyWith(fontSize: s['id']);
                  });
                }
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildLineSpacingSelector(bool isDark, Color textColor, Color subtitleColor, Color cardBorder, Color accent) {
    final spacings = [
      {'id': 'compact', 'label': 'Compact'},
      {'id': 'relaxed', 'label': 'Relaxed'},
      {'id': 'spacious', 'label': 'Spacious'},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Line Spacing',
          style: TextStyle(fontSize: 12.5, color: subtitleColor, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: spacings.map((sp) {
            final isSelected = _settings.lineSpacing == sp['id'];
            return ChoiceChip(
              label: Text(sp['label'] as String),
              selected: isSelected,
              selectedColor: accent,
              backgroundColor: isDark ? const Color(0xFF1B2822) : Colors.white,
              side: BorderSide(
                color: isSelected ? accent : cardBorder,
              ),
              labelStyle: TextStyle(
                color: isSelected
                    ? (isDark ? const Color(0xFF0F261E) : Colors.white)
                    : textColor,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 12,
              ),
              onSelected: (val) {
                if (val) {
                  setState(() {
                    _settings = _settings.copyWith(lineSpacing: sp['id']);
                  });
                }
              },
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildBackgroundOptions(bool isDark, Color textColor, Color subtitleColor, Color cardBorder, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Gallery Button & Restore Default Button
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: accent,
                  side: BorderSide(color: accent),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                onPressed: _pickGalleryImage,
                icon: const Icon(Icons.photo_library_outlined, size: 18),
                label: const Text('Choose from Gallery', style: TextStyle(fontWeight: FontWeight.w600)),
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              tooltip: 'Restore Default Coffee Paper',
              icon: Icon(Icons.restore, color: accent),
              onPressed: () {
                setState(() {
                  _settings = _settings.copyWith(
                    backgroundType: 'default',
                    backgroundValue: '',
                  );
                });
              },
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Presets & Solid Colors Row
        Text(
          'Aesthetic Presets & Colors',
          style: TextStyle(fontSize: 12.5, color: subtitleColor, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildBgChip('default', '', '☕ Coffee Paper', isDark, textColor, cardBorder, accent),
            _buildBgChip('preset', 'vintage_parchment', '📜 Vintage Parchment', isDark, textColor, cardBorder, accent),
            _buildBgChip('preset', 'rose_scrapbook', '🌸 Rose Scrapbook', isDark, textColor, cardBorder, accent),
            _buildBgChip('preset', 'sage_pressed_leaves', '🌿 Sage Leaves', isDark, textColor, cardBorder, accent),
            _buildBgChip('preset', 'lavender_memories', '💜 Lavender Linen', isDark, textColor, cardBorder, accent),
            _buildBgChip('solid', '#FAF7F2', '🤍 Warm Ivory', isDark, textColor, cardBorder, accent),
            _buildBgChip('solid', '#FDF0E7', '🍑 Soft Peach', isDark, textColor, cardBorder, accent),
            _buildBgChip('gradient', 'warm_sunset', '🌅 Warm Sunset', isDark, textColor, cardBorder, accent),
            _buildBgChip('gradient', 'morning_mist', '🌫️ Morning Mist', isDark, textColor, cardBorder, accent),
          ],
        ),
      ],
    );
  }

  Widget _buildBgChip(String type, String value, String label, bool isDark, Color textColor, Color cardBorder, Color accent) {
    final isSelected = _settings.backgroundType == type &&
        (value.isEmpty ? _settings.backgroundValue.isEmpty : _settings.backgroundValue == value);

    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      selectedColor: accent,
      backgroundColor: isDark ? const Color(0xFF1B2822) : Colors.white,
      side: BorderSide(
        color: isSelected ? accent : cardBorder,
      ),
      labelStyle: TextStyle(
        color: isSelected
            ? (isDark ? const Color(0xFF0F261E) : Colors.white)
            : textColor,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        fontSize: 12,
      ),
      onSelected: (val) {
        if (val) {
          setState(() {
            _settings = _settings.copyWith(
              backgroundType: type,
              backgroundValue: value,
            );
          });
        }
      },
    );
  }

  Widget _buildReminderCard(bool isDark, Color textColor, Color subtitleColor, Color cardBg, Color cardBorder, Color accent) {
    return MioraCard(
      borderRadius: 16,
      backgroundColor: cardBg,
      borderColor: cardBorder,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Reminder Time: ${_settings.formattedReminderTime}',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5, color: textColor),
              ),
              const SizedBox(height: 2),
              Text(
                'Gentle daily reflection nudge',
                style: TextStyle(fontSize: 11.5, color: subtitleColor),
              ),
            ],
          ),
          Row(
            children: [
              IconButton(
                icon: Icon(Icons.access_time_rounded, color: accent),
                onPressed: _pickReminderTime,
              ),
              Switch(
                value: _settings.remindersEnabled,
                activeTrackColor: accent,
                onChanged: (val) {
                  setState(() {
                    _settings = _settings.copyWith(remindersEnabled: val);
                  });
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}

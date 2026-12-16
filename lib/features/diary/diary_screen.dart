import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/diary_background.dart';
import '../../core/widgets/miora_card.dart';
import '../../models/diary_entry.dart';
import '../../models/diary_settings.dart';
import '../../services/diary_service.dart';
import 'diary_customization_sheet.dart';
import 'diary_entry_detail_screen.dart';
import 'diary_entry_edit_screen.dart';

/// DiaryScreen is a true personal calendar-first journal sanctuary.
/// Displays month-by-month calendar view with entry indicators, date selection,
/// multi-entry support per date, cozy coffee paper background, and full typography customization.
/// Fully adaptive with clear visibility in both Dark and Light modes.
class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key});

  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  DiaryService? _diaryService;
  DiarySettings _settings = const DiarySettings();
  List<DiaryEntry> _allEntries = [];
  List<DiaryEntry> _selectedDateEntries = [];
  Set<String> _entryDateKeys = {}; // 'YYYY-MM-DD'

  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _selectedDate = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDiaryData();
  }

  String _dateKey(DateTime dt) {
    return '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadDiaryData() async {
    setState(() => _isLoading = true);
    final service = await DiaryService.init();
    final settings = await service.getDiarySettings();
    final all = await service.getEntries();

    final dateKeys = <String>{};
    for (final e in all) {
      dateKeys.add(_dateKey(e.date));
    }

    final dayEntries = all.where((e) {
      return e.date.year == _selectedDate.year &&
          e.date.month == _selectedDate.month &&
          e.date.day == _selectedDate.day;
    }).toList();

    if (mounted) {
      setState(() {
        _diaryService = service;
        _settings = settings;
        _allEntries = all;
        _entryDateKeys = dateKeys;
        _selectedDateEntries = dayEntries;
        _isLoading = false;
      });
    }
  }

  void _onSelectDate(DateTime date) {
    setState(() {
      _selectedDate = DateTime(date.year, date.month, date.day);
      _selectedDateEntries = _allEntries.where((e) {
        return e.date.year == _selectedDate.year &&
            e.date.month == _selectedDate.month &&
            e.date.day == _selectedDate.day;
      }).toList();
    });
  }

  void _previousMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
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
      await _diaryService?.saveDiarySettings(updated);
      setState(() {
        _settings = updated;
      });
    }
  }

  Future<void> _createNewEntryForSelectedDate() async {
    final created = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => DiaryEntryEditScreen(
          initialDate: _selectedDate,
          diarySettings: _settings,
        ),
      ),
    );

    if (created == true) {
      _loadDiaryData();
    }
  }

  String _formatMonthYear(DateTime dt) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[dt.month - 1]} ${dt.year}';
  }

  String _formatSelectedDate(DateTime dt) {
    const months = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
  }

  Future<void> _pickMonth() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _focusedMonth,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      helpText: 'Select Month & Year',
    );
    if (picked != null) {
      setState(() {
        _focusedMonth = DateTime(picked.year, picked.month, 1);
        _selectedDate = DateTime(picked.year, picked.month, picked.day);
        _selectedDateEntries = _allEntries.where((e) {
          return e.date.year == _selectedDate.year &&
              e.date.month == _selectedDate.month &&
              e.date.day == _selectedDate.day;
        }).toList();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final textColor = isDark ? const Color(0xFFE8F5EE) : const Color(0xFF2B231B);
    final subtitleColor = isDark ? const Color(0xFF9EB5A7) : const Color(0xFF5E4F41);
    final accentPrimary = isDark ? AppColors.darkPrimary : const Color(0xFF8B5E3C);

    return DiaryBackground(
      settings: _settings,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: Text(
            'DIARY',
            style: GoogleFonts.cinzel(
              fontWeight: FontWeight.w700,
              letterSpacing: 3,
              fontSize: 20,
              color: textColor,
            ),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              icon: Icon(Icons.refresh_rounded, color: textColor),
              tooltip: 'Refresh Entries',
              onPressed: _loadDiaryData,
            ),
            IconButton(
              icon: Icon(Icons.palette_outlined, color: textColor),
              tooltip: 'Customize Journal',
              onPressed: _openCustomizationSheet,
            ),
          ],
        ),
        body: SafeArea(
          child: _isLoading
              ? Center(
                  child: CircularProgressIndicator(
                    color: accentPrimary,
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 680),
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 8.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Subtitle: "Your private little corner"
                          Center(
                            child: Text(
                              '"Your private little corner"',
                              style: GoogleFonts.caveat(
                                fontSize: 20,
                                fontStyle: FontStyle.italic,
                                color: subtitleColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),

                          // CALENDAR CARD
                          _buildCalendarCard(isDark, textColor, subtitleColor, accentPrimary),

                          const SizedBox(height: 20),

                          // SELECTED DATE HEADER & WRITE BUTTON
                          _buildSelectedDateSection(isDark, textColor, subtitleColor, accentPrimary),

                          const SizedBox(height: 14),

                          // ENTRIES FOR SELECTED DATE
                          if (_selectedDateEntries.isEmpty)
                            _buildEmptyDayCard(isDark, textColor, subtitleColor)
                          else
                            ..._selectedDateEntries.map((entry) => _buildEntryCard(entry, isDark, textColor)),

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

  Widget _buildCalendarCard(bool isDark, Color textColor, Color subtitleColor, Color accentPrimary) {
    final cardBgColor = isDark ? const Color(0xFF182620).withValues(alpha: 0.94) : Colors.white.withValues(alpha: 0.88);
    final cardBorderColor = isDark ? const Color(0xFF2F4538) : const Color(0xFFDACBB7);
    final dividerColor = isDark ? const Color(0xFF283D31) : const Color(0xFFE8DFD3);

    return MioraCard(
      borderRadius: 20,
      backgroundColor: cardBgColor,
      borderColor: cardBorderColor,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Month Header with Navigation
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: Icon(Icons.chevron_left_rounded, color: textColor),
                onPressed: _previousMonth,
                tooltip: 'Previous Month',
              ),
              InkWell(
                onTap: _pickMonth,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _formatMonthYear(_focusedMonth),
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.w700,
                          fontSize: 17,
                          color: textColor,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.arrow_drop_down, size: 20, color: subtitleColor),
                    ],
                  ),
                ),
              ),
              IconButton(
                icon: Icon(Icons.chevron_right_rounded, color: textColor),
                onPressed: _nextMonth,
                tooltip: 'Next Month',
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Days of Week Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _WeekdayLabel('Sun', subtitleColor),
              _WeekdayLabel('Mon', subtitleColor),
              _WeekdayLabel('Tue', subtitleColor),
              _WeekdayLabel('Wed', subtitleColor),
              _WeekdayLabel('Thu', subtitleColor),
              _WeekdayLabel('Fri', subtitleColor),
              _WeekdayLabel('Sat', subtitleColor),
            ],
          ),
          Divider(color: dividerColor, height: 16),

          // Calendar Grid
          _buildMonthGrid(isDark, textColor, accentPrimary),
        ],
      ),
    );
  }

  Widget _buildMonthGrid(bool isDark, Color textColor, Color accentPrimary) {
    final year = _focusedMonth.year;
    final month = _focusedMonth.month;

    final firstDayOfMonth = DateTime(year, month, 1);
    final daysInMonth = DateTime(year, month + 1, 0).day;

    // weekday is 1 for Mon, 7 for Sun. Convert so Sun = 0
    final startWeekday = firstDayOfMonth.weekday % 7;

    final totalSlots = startWeekday + daysInMonth;
    final rowCount = (totalSlots / 7).ceil();

    return Column(
      children: List.generate(rowCount, (rowIndex) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 3.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(7, (colIndex) {
              final slotIndex = rowIndex * 7 + colIndex;
              final dayNumber = slotIndex - startWeekday + 1;

              if (dayNumber < 1 || dayNumber > daysInMonth) {
                return const SizedBox(width: 36, height: 36);
              }

              final cellDate = DateTime(year, month, dayNumber);
              final isSelected = cellDate.year == _selectedDate.year &&
                  cellDate.month == _selectedDate.month &&
                  cellDate.day == _selectedDate.day;

              final isToday = cellDate.year == DateTime.now().year &&
                  cellDate.month == DateTime.now().month &&
                  cellDate.day == DateTime.now().day;

              final hasEntries = _entryDateKeys.contains(_dateKey(cellDate));

              return InkWell(
                onTap: () => _onSelectDate(cellDate),
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: isSelected
                        ? accentPrimary
                        : (isToday
                            ? (isDark ? const Color(0xFF284033) : const Color(0xFFDCC8B3))
                            : Colors.transparent),
                    border: isToday && !isSelected
                        ? Border.all(color: accentPrimary, width: 1.2)
                        : null,
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Text(
                        '$dayNumber',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: (isSelected || isToday) ? FontWeight.bold : FontWeight.w500,
                          color: isSelected
                              ? (isDark ? const Color(0xFF0F261E) : Colors.white)
                              : textColor,
                        ),
                      ),
                      if (hasEntries)
                        Positioned(
                          bottom: 2,
                          child: Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isSelected
                                  ? (isDark ? const Color(0xFF0F261E) : Colors.white)
                                  : const Color(0xFFC86D51),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ),
        );
      }),
    );
  }

  Widget _buildSelectedDateSection(bool isDark, Color textColor, Color subtitleColor, Color accentPrimary) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatSelectedDate(_selectedDate),
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: textColor,
                ),
              ),
              Text(
                _selectedDateEntries.isEmpty
                    ? 'No entries for this day'
                    : '${_selectedDateEntries.length} ${_selectedDateEntries.length == 1 ? "entry" : "entries"}',
                style: TextStyle(
                  fontSize: 12.5,
                  color: subtitleColor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: accentPrimary,
            foregroundColor: isDark ? const Color(0xFF0F261E) : Colors.white,
            elevation: 2,
            minimumSize: const Size(0, 44),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          onPressed: _createNewEntryForSelectedDate,
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: const Text(
            '+ Write for this day',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyDayCard(bool isDark, Color textColor, Color subtitleColor) {
    final cardBgColor = isDark ? const Color(0xFF182620).withValues(alpha: 0.85) : Colors.white.withValues(alpha: 0.82);
    final cardBorderColor = isDark ? const Color(0xFF2F4538) : const Color(0xFFE2D6C5);

    return MioraCard(
      borderRadius: 18,
      backgroundColor: cardBgColor,
      borderColor: cardBorderColor,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      child: Column(
        children: [
          Icon(
            Icons.auto_stories_outlined,
            size: 40,
            color: isDark ? const Color(0xFF7A9889) : const Color(0xFFA89481),
          ),
          const SizedBox(height: 10),
          Text(
            'A quiet day on the page',
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w600,
              fontSize: 15,
              color: textColor,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Tap "+ Write for this day" to preserve a thought, memory, or reflection.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: subtitleColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryCard(DiaryEntry entry, bool isDark, Color textColor) {
    final cardBgColor = isDark ? const Color(0xFF182620).withValues(alpha: 0.94) : Colors.white.withValues(alpha: 0.90);
    final cardBorderColor = isDark ? const Color(0xFF2F4538) : const Color(0xFFDACBB7);
    final tagBgColor = isDark ? const Color(0xFF22352B) : const Color(0xFFF2EAE0);
    final tagBorderColor = isDark ? const Color(0xFF334A3D) : const Color(0xFFDFD1C0);

    final textStyle = _settings.getJournalTextStyle(
      color: textColor,
      customSize: 14.5,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: MioraCard(
        borderRadius: 18,
        backgroundColor: cardBgColor,
        borderColor: cardBorderColor,
        padding: const EdgeInsets.all(16),
        onTap: () async {
          final changed = await Navigator.of(context).push<bool>(
            MaterialPageRoute(
              builder: (_) => DiaryEntryDetailScreen(
                entryId: entry.id,
                diarySettings: _settings,
              ),
            ),
          );
          if (changed == true) {
            _loadDiaryData();
          }
        },
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title & Mood
            Row(
              children: [
                if (entry.moodItem != null) ...[
                  Text(
                    entry.moodItem!.emoji,
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(width: 8),
                ],
                Expanded(
                  child: Text(
                    entry.title.isNotEmpty ? entry.title : 'Reflections',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.w700,
                      fontSize: 15.5,
                      color: textColor,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 14,
                  color: isDark ? const Color(0xFF7A9889) : const Color(0xFF9E8A77),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Excerpt in chosen journal font
            Text(
              entry.body,
              style: textStyle,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 10),

            // Tags row
            if (entry.tags.isNotEmpty)
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: entry.tags.map((tag) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: tagBgColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: tagBorderColor, width: 0.8),
                    ),
                    child: Text(
                      tag.startsWith('#') ? tag : '#$tag',
                      style: TextStyle(
                        fontSize: 11,
                        color: textColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
    );
  }
}

class _WeekdayLabel extends StatelessWidget {
  final String label;
  final Color color;
  const _WeekdayLabel(this.label, this.color);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      child: Center(
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ),
    );
  }
}

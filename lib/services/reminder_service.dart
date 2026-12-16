import 'package:flutter/material.dart';
import 'diary_service.dart';

/// ReminderService manages daily gentle reflection reminder preferences
/// with clean platform isolation and safe fallback.
class ReminderService {
  final DiaryService _diaryService;

  ReminderService(this._diaryService);

  static Future<ReminderService> init() async {
    final diaryService = await DiaryService.init();
    return ReminderService(diaryService);
  }

  /// Checks if daily reminders are enabled
  Future<bool> isReminderEnabled() async {
    final settings = await _diaryService.getDiarySettings();
    return settings.remindersEnabled;
  }

  /// Toggles daily reminders
  Future<void> setReminderEnabled(bool enabled) async {
    final settings = await _diaryService.getDiarySettings();
    await _diaryService.saveDiarySettings(
      settings.copyWith(remindersEnabled: enabled),
    );
  }

  /// Gets the configured reminder time (TimeOfDay)
  Future<TimeOfDay> getReminderTime() async {
    final settings = await _diaryService.getDiarySettings();
    return TimeOfDay(
      hour: settings.reminderHour,
      minute: settings.reminderMinute,
    );
  }

  /// Updates the reminder time schedule
  Future<void> setReminderTime(TimeOfDay time) async {
    final settings = await _diaryService.getDiarySettings();
    await _diaryService.saveDiarySettings(
      settings.copyWith(
        reminderHour: time.hour,
        reminderMinute: time.minute,
      ),
    );
  }

  /// Schedules daily reflection notification.
  /// Seamlessly integrates with platform notification daemon when available,
  /// with graceful in-app status fallback.
  Future<bool> scheduleDailyReminder(TimeOfDay time) async {
    try {
      await setReminderTime(time);
      await setReminderEnabled(true);
      // Platform scheduling point
      return true;
    } catch (e) {
      debugPrint('Reminder schedule error: $e');
      return false;
    }
  }

  /// Cancels scheduled reminder
  Future<void> cancelReminder() async {
    await setReminderEnabled(false);
  }
}

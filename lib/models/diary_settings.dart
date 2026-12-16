import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// DiarySettings holds personalization preferences and reminder schedules for journaling.
class DiarySettings {
  final String fontFamily; // 'clean', 'serif', 'handwritten', 'typewriter', 'rounded'
  final String fontSize; // 'small', 'medium', 'large', 'xlarge'
  final String lineSpacing; // 'compact', 'relaxed', 'spacious'
  final String backgroundType; // 'default', 'preset', 'solid', 'gradient', 'gallery'
  final String backgroundValue; // URL, preset name, hex color, or local file path
  final String defaultThemeStyle; // legacy fallback 'default', 'sage', etc.
  final bool showMoodIndicator;
  final bool remindersEnabled;
  final int reminderHour; // 0-23 (default: 20 -> 8:00 PM)
  final int reminderMinute; // 0-59

  const DiarySettings({
    this.fontFamily = 'handwritten',
    this.fontSize = 'medium',
    this.lineSpacing = 'relaxed',
    this.backgroundType = 'default',
    this.backgroundValue = '',
    this.defaultThemeStyle = 'default',
    this.showMoodIndicator = true,
    this.remindersEnabled = true,
    this.reminderHour = 20,
    this.reminderMinute = 0,
  });

  DiarySettings copyWith({
    String? fontFamily,
    String? fontSize,
    String? lineSpacing,
    String? backgroundType,
    String? backgroundValue,
    String? defaultThemeStyle,
    bool? showMoodIndicator,
    bool? remindersEnabled,
    int? reminderHour,
    int? reminderMinute,
  }) {
    return DiarySettings(
      fontFamily: fontFamily ?? this.fontFamily,
      fontSize: fontSize ?? this.fontSize,
      lineSpacing: lineSpacing ?? this.lineSpacing,
      backgroundType: backgroundType ?? this.backgroundType,
      backgroundValue: backgroundValue ?? this.backgroundValue,
      defaultThemeStyle: defaultThemeStyle ?? this.defaultThemeStyle,
      showMoodIndicator: showMoodIndicator ?? this.showMoodIndicator,
      remindersEnabled: remindersEnabled ?? this.remindersEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'fontFamily': fontFamily,
      'fontSize': fontSize,
      'lineSpacing': lineSpacing,
      'backgroundType': backgroundType,
      'backgroundValue': backgroundValue,
      'defaultThemeStyle': defaultThemeStyle,
      'showMoodIndicator': showMoodIndicator,
      'remindersEnabled': remindersEnabled,
      'reminderHour': reminderHour,
      'reminderMinute': reminderMinute,
    };
  }

  factory DiarySettings.fromMap(Map<String, dynamic> map) {
    return DiarySettings(
      fontFamily: map['fontFamily'] as String? ?? 'handwritten',
      fontSize: map['fontSize'] as String? ?? 'medium',
      lineSpacing: map['lineSpacing'] as String? ?? 'relaxed',
      backgroundType: map['backgroundType'] as String? ?? 'default',
      backgroundValue: map['backgroundValue'] as String? ?? '',
      defaultThemeStyle: map['defaultThemeStyle'] as String? ?? 'default',
      showMoodIndicator: map['showMoodIndicator'] as bool? ?? true,
      remindersEnabled: map['remindersEnabled'] as bool? ?? true,
      reminderHour: map['reminderHour'] as int? ?? 20,
      reminderMinute: map['reminderMinute'] as int? ?? 0,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory DiarySettings.fromJson(String source) {
    try {
      final map = jsonDecode(source) as Map<String, dynamic>;
      return DiarySettings.fromMap(map);
    } catch (_) {
      return const DiarySettings();
    }
  }

  /// Formatted reminder time display
  String get formattedReminderTime {
    final hour = reminderHour % 12 == 0 ? 12 : reminderHour % 12;
    final minute = reminderMinute.toString().padLeft(2, '0');
    final period = reminderHour >= 12 ? 'PM' : 'AM';
    return '$hour:$minute $period';
  }

  /// Resolved font size in points
  double get resolvedFontSize {
    switch (fontSize) {
      case 'small':
        return 14.0;
      case 'medium':
        return 16.5;
      case 'large':
        return 19.0;
      case 'xlarge':
        return 22.0;
      default:
        return 16.5;
    }
  }

  /// Resolved line height multiplier
  double get resolvedLineHeight {
    switch (lineSpacing) {
      case 'compact':
        return 1.35;
      case 'relaxed':
        return 1.65;
      case 'spacious':
        return 2.0;
      default:
        return 1.65;
    }
  }

  /// Resolved TextStyle for journal body
  TextStyle getJournalTextStyle({
    Color color = const Color(0xFF2B231B),
    FontWeight fontWeight = FontWeight.normal,
    double? customSize,
  }) {
    final size = customSize ?? resolvedFontSize;
    final height = resolvedLineHeight;

    switch (fontFamily.toLowerCase()) {
      case 'clean':
        return GoogleFonts.plusJakartaSans(
          fontSize: size,
          height: height,
          color: color,
          fontWeight: fontWeight,
        );
      case 'serif':
        return GoogleFonts.playfairDisplay(
          fontSize: size,
          height: height,
          color: color,
          fontWeight: fontWeight,
        );
      case 'typewriter':
        return GoogleFonts.specialElite(
          fontSize: size,
          height: height,
          color: color,
          fontWeight: fontWeight,
        );
      case 'rounded':
        return GoogleFonts.nunito(
          fontSize: size,
          height: height,
          color: color,
          fontWeight: fontWeight,
        );
      case 'handwritten':
      default:
        return GoogleFonts.caveat(
          fontSize: size + 3.0, // Handwritten looks best slightly larger
          height: height,
          color: color,
          fontWeight: fontWeight == FontWeight.bold ? FontWeight.bold : FontWeight.w500,
        );
    }
  }
}

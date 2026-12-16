import 'package:flutter/material.dart';

/// AppColors defines the soothing, nature-inspired, and emotion-aware color palette for Miora.
///
/// Palette Philosophy:
/// - Warm ivory/cream backgrounds for comfort and warmth.
/// - Sage / deep forest greens for primary accents and grounding.
/// - Soft lavender for gentle reflection and wisdom.
/// - Calm blue for peaceful, serene emotional states.
/// - Warm yellow / amber for joy and happiness.
/// - Soft coral / muted terracotta for gentle attention.
/// - Soft muted red only for distress or negative emotional states.
class AppColors {
  AppColors._();

  // ==========================================
  // LIGHT PALETTE (Warm Ivory, Sage & Lavender)
  // ==========================================
  static const Color lightBackground = Color(0xFFFAF7F2); // Warm Cream
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightCard = Color(0xFFF3EFE8);
  static const Color lightCardElevated = Color(0xFFFFFFFF);
  static const Color lightPrimary = Color(0xFF2D5A4C); // Deep Calming Sage
  static const Color lightPrimaryContainer = Color(0xFFDCEBE4);
  static const Color lightOnPrimaryContainer = Color(0xFF13362C);

  static const Color lightSecondary = Color(0xFF7E7AB9); // Soft Lavender
  static const Color lightSecondaryContainer = Color(0xFFEDEAF8);
  static const Color lightOnSecondaryContainer = Color(0xFF2B285C);

  static const Color lightAccent = Color(0xFFE07A5F); // Warm Coral
  static const Color lightAccentContainer = Color(0xFFFFECE5);

  static const Color lightTextPrimary = Color(0xFF1F2824);
  static const Color lightTextSecondary = Color(0xFF5A6B63);
  static const Color lightTextTertiary = Color(0xFF8E9E96);
  static const Color lightBorder = Color(0xFFE5DFD4);

  // ==========================================
  // DARK PALETTE (Deep Slate, Mint Sage & Lavender)
  // ==========================================
  static const Color darkBackground = Color(0xFF121715);
  static const Color darkSurface = Color(0xFF1A221E);
  static const Color darkCard = Color(0xFF212C27);
  static const Color darkCardElevated = Color(0xFF27342F);
  static const Color darkPrimary = Color(0xFF86CCA9); // Soft Mint Sage
  static const Color darkPrimaryContainer = Color(0xFF1E4537);
  static const Color darkOnPrimaryContainer = Color(0xFFD6F3E6);

  static const Color darkSecondary = Color(0xFFABA7E8); // Light Lavender
  static const Color darkSecondaryContainer = Color(0xFF35325E);
  static const Color darkOnSecondaryContainer = Color(0xFFEAE8FD);

  static const Color darkAccent = Color(0xFFFF9277);
  static const Color darkAccentContainer = Color(0xFF4A251C);

  static const Color darkTextPrimary = Color(0xFFF0F5F2);
  static const Color darkTextSecondary = Color(0xFFA1B2AA);
  static const Color darkTextTertiary = Color(0xFF70837B);
  static const Color darkBorder = Color(0xFF2F3F37);

  // ==========================================
  // EMOTIONAL MOOD PALETTE (8 Distinct States)
  // ==========================================
  // 1. Happy 😊 (Warm Golden Yellow)
  static const Color moodHappy = Color(0xFFE8A838);
  static const Color moodHappyBg = Color(0xFFFEF6E6);
  static const Color moodHappyBgDark = Color(0xFF382A12);

  // 2. Calm 😌 (Serene Mint Sage)
  static const Color moodCalm = Color(0xFF3E8D74);
  static const Color moodCalmBg = Color(0xFFE8F5F0);
  static const Color moodCalmBgDark = Color(0xFF143026);

  // 3. Okay 🙂 (Peaceful Sky Blue)
  static const Color moodOkay = Color(0xFF4A89B0);
  static const Color moodOkayBg = Color(0xFFEBF4FA);
  static const Color moodOkayBgDark = Color(0xFF172C3A);

  // 4. Bored 😐 (Soft Muted Slate)
  static const Color moodBored = Color(0xFF7D8C85);
  static const Color moodBoredBg = Color(0xFFEFF2F0);
  static const Color moodBoredBgDark = Color(0xFF252D2A);

  // 5. Lonely 🥺 (Gentle Periwinkle / Lavender)
  static const Color moodLonely = Color(0xFF7B78C7);
  static const Color moodLonelyBg = Color(0xFFF0EEFA);
  static const Color moodLonelyBgDark = Color(0xFF242247);

  // 6. Anxious 😟 (Warm Amber / Apricot)
  static const Color moodAnxious = Color(0xFFDC7D42);
  static const Color moodAnxiousBg = Color(0xFFFDF0E7);
  static const Color moodAnxiousBgDark = Color(0xFF3B2011);

  // 7. Sad 😔 (Soft Indigo / Ocean Blue)
  static const Color moodSad = Color(0xFF4C6E96);
  static const Color moodSadBg = Color(0xFFEAF0F7);
  static const Color moodSadBgDark = Color(0xFF172638);

  // 8. Angry 😠 (Muted Warm Crimson)
  static const Color moodAngry = Color(0xFFD64D4D);
  static const Color moodAngryBg = Color(0xFFFCEAEA);
  static const Color moodAngryBgDark = Color(0xFF381414);

  // System Status
  static const Color success = Color(0xFF3E9B6E);
  static const Color warning = Color(0xFFE5A134);
  static const Color error = Color(0xFFD94D43);
}

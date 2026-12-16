import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../constants/app_constants.dart';
import '../../models/diary_settings.dart';

/// DiaryBackground renders the cozy personal journal aesthetic.
/// Uses the coffee-paper / floral scrapbook background by default, with support for
/// presets, solid colors, soft gradients, and custom gallery image persistence.
/// Fully adaptive with night parchment and dark mode support.
class DiaryBackground extends StatelessWidget {
  final Widget child;
  final DiarySettings? settings;
  final double overlayOpacity;

  const DiaryBackground({
    super.key,
    required this.child,
    this.settings,
    this.overlayOpacity = 0.08,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgType = settings?.backgroundType ?? 'default';
    final bgValue = settings?.backgroundValue ?? '';

    Widget backgroundWidget;

    if (bgType == 'gallery' && bgValue.isNotEmpty) {
      // Local image file from user's gallery
      if (kIsWeb) {
        backgroundWidget = Image.network(
          bgValue,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => _buildDefaultPaperBackground(isDark),
        );
      } else {
        final file = File(bgValue);
        if (file.existsSync()) {
          backgroundWidget = Image.file(
            file,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => _buildDefaultPaperBackground(isDark),
          );
        } else {
          backgroundWidget = _buildDefaultPaperBackground(isDark);
        }
      }
    } else if (bgType == 'solid' && bgValue.isNotEmpty) {
      // Solid color background
      final fallback = isDark ? const Color(0xFF14201A) : const Color(0xFFF9F5EE);
      final color = _parseColor(bgValue, fallback);
      backgroundWidget = Container(color: color);
    } else if (bgType == 'gradient' && bgValue.isNotEmpty) {
      // Soft gradient background
      backgroundWidget = Container(
        decoration: BoxDecoration(
          gradient: _getGradient(bgValue, isDark),
        ),
      );
    } else if (bgType == 'preset' && bgValue.isNotEmpty) {
      // Built-in aesthetic presets
      backgroundWidget = _buildPresetBackground(bgValue, isDark);
    } else {
      // Default Coffee Paper / Scrapbook / Flower aesthetic
      backgroundWidget = _buildDefaultPaperBackground(isDark);
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Base Warm Parchment Foundation
        Container(color: isDark ? const Color(0xFF0E1612) : const Color(0xFFF6F0E6)),

        // 2. The Selected Diary Background Layer
        backgroundWidget,

        // 3. Subtle Paper Tint for Reading Comfort & Authenticity
        Container(
          color: Colors.black.withValues(
            alpha: isDark ? 0.48 : overlayOpacity,
          ),
        ),

        // 4. Foreground Content
        child,
      ],
    );
  }

  Widget _buildDefaultPaperBackground(bool isDark) {
    return Image.asset(
      AppConstants.diaryDefaultBackgroundAsset,
      fit: BoxFit.cover,
      alignment: Alignment.center,
      errorBuilder: (context, error, stackTrace) {
        return Image.network(
          AppConstants.diaryDefaultBackgroundUrl,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (context, error, stackTrace) {
            // Fallback to warm botanical parchment pattern
            return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? const [
                          Color(0xFF14221B),
                          Color(0xFF0F1A14),
                          Color(0xFF16241D),
                        ]
                      : const [
                          Color(0xFFF7F2E7),
                          Color(0xFFEFE8D6),
                          Color(0xFFF3EDE0),
                        ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPresetBackground(String presetKey, bool isDark) {
    if (isDark) {
      switch (presetKey) {
        case 'vintage_parchment':
          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1C2720), Color(0xFF131D18)],
              ),
            ),
          );
        case 'rose_scrapbook':
          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF261D22), Color(0xFF191316)],
              ),
            ),
          );
        case 'sage_pressed_leaves':
          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF182921), Color(0xFF111E18)],
              ),
            ),
          );
        case 'lavender_memories':
          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1F1C2A), Color(0xFF14121C)],
              ),
            ),
          );
        default:
          return _buildDefaultPaperBackground(isDark);
      }
    }

    switch (presetKey) {
      case 'vintage_parchment':
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFF5EFE6), Color(0xFFEADBCE)],
            ),
          ),
        );
      case 'rose_scrapbook':
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFBF2EF), Color(0xFFF2E0DB)],
            ),
          ),
        );
      case 'sage_pressed_leaves':
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFF0F5F2), Color(0xFFDEE9E3)],
            ),
          ),
        );
      case 'lavender_memories':
        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF4F2FA), Color(0xFFE4E0F3)],
            ),
          ),
        );
      default:
        return _buildDefaultPaperBackground(isDark);
    }
  }

  LinearGradient _getGradient(String key, bool isDark) {
    if (isDark) {
      switch (key) {
        case 'warm_sunset':
          return const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF281E1C), Color(0xFF131A24)],
          );
        case 'morning_mist':
          return const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF162024), Color(0xFF10171C)],
          );
        case 'autumn_wood':
          return const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF2B2016), Color(0xFF1A130C)],
          );
        default:
          return const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF182620), Color(0xFF0F1914)],
          );
      }
    }

    switch (key) {
      case 'warm_sunset':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFF1EB), Color(0xFFACE0F9)],
        );
      case 'morning_mist':
        return const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFEBF4F5), Color(0xFFB5C6E0)],
        );
      case 'autumn_wood':
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFBE9D0), Color(0xFFE6BA95)],
        );
      default:
        return const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFDFBF7), Color(0xFFEDE5D8)],
        );
    }
  }

  Color _parseColor(String hexString, Color fallback) {
    try {
      final buffer = StringBuffer();
      if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
      buffer.write(hexString.replaceFirst('#', ''));
      return Color(int.parse(buffer.toString(), radix: 16));
    } catch (_) {
      return fallback;
    }
  }
}

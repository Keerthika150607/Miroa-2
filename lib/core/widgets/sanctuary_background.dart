import 'dart:ui';
import 'package:flutter/material.dart';
import '../constants/app_constants.dart';

/// SanctuaryBackground wraps screens in the Enchanted Pathway / Night Garden background.
/// Uses a layered design with subtle dark overlay, soft vignette, and crisp readable contrast.
class SanctuaryBackground extends StatelessWidget {
  final Widget child;
  final bool hasOverlay;
  final double overlayOpacity;
  final bool enableBlur;

  const SanctuaryBackground({
    super.key,
    required this.child,
    this.hasOverlay = true,
    this.overlayOpacity = 0.25,
    this.enableBlur = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      fit: StackFit.expand,
      children: [
        // 1. Base Gradient Fallback
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isDark
                  ? [
                      const Color(0xFF161324),
                      const Color(0xFF1D1B36),
                      const Color(0xFF131A2E),
                    ]
                  : [
                      const Color(0xFFFAF5FF),
                      const Color(0xFFF3F7FF),
                      const Color(0xFFFFF7F2),
                    ],
            ),
          ),
        ),

        // 2. Whole App Background Asset Image
        Image.asset(
          AppConstants.mainAppBackgroundAsset,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          errorBuilder: (context, error, stackTrace) {
            return Image.network(
              AppConstants.mainAppBackgroundUrl,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: isDark
                          ? [
                              const Color(0xFF161324),
                              const Color(0xFF1D1B36),
                              const Color(0xFF131A2E),
                            ]
                          : [
                              const Color(0xFFFAF5FF),
                              const Color(0xFFF3F7FF),
                              const Color(0xFFFFF7F2),
                            ],
                    ),
                  ),
                );
              },
            );
          },
        ),

        // 3. Layered Sanctuary Tint for optimal legibility & vivid color balance
        if (hasOverlay)
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: isDark
                    ? [
                        Colors.black.withValues(alpha: overlayOpacity + 0.25),
                        const Color(0xFF121422).withValues(alpha: overlayOpacity + 0.15),
                        Colors.black.withValues(alpha: overlayOpacity + 0.35),
                      ]
                    : [
                        Colors.white.withValues(alpha: overlayOpacity * 0.4),
                        Colors.white.withValues(alpha: overlayOpacity * 0.2),
                        Colors.white.withValues(alpha: overlayOpacity * 0.6),
                      ],
              ),
            ),
          ),

        // 4. Optional Light Backdrop Blur for deep focus
        if (enableBlur)
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
            child: Container(color: Colors.transparent),
          ),

        // 5. Content child
        child,
      ],
    );
  }
}

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// MioraCard provides a consistently styled rounded card (22dp)
/// with subtle border, soft background, and optional click interaction.
class MioraCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onTap;
  final Color? backgroundColor;
  final Color? borderColor;
  final double borderRadius;
  final bool hasShadow;
  final bool isGlass;

  const MioraCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.margin,
    this.onTap,
    this.backgroundColor,
    this.borderColor,
    this.borderRadius = 22,
    this.hasShadow = true,
    this.isGlass = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final defaultBg = backgroundColor ??
        (isGlass
            ? (isDark
                ? const Color(0xFF17241E).withValues(alpha: 0.75)
                : const Color(0xFFFFFFFF).withValues(alpha: 0.85))
            : (isDark
                ? const Color(0xFF1E2B25).withValues(alpha: 0.82)
                : Colors.white.withValues(alpha: 0.92)));

    final defaultBorder = borderColor ??
        (isDark
            ? (isGlass
                ? const Color(0xFF86CCA9).withValues(alpha: 0.25)
                : AppColors.darkBorder.withValues(alpha: 0.6))
            : (isGlass
                ? Colors.white.withValues(alpha: 0.60)
                : AppColors.lightBorder.withValues(alpha: 0.8)));

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(borderRadius),
      side: BorderSide(color: defaultBorder, width: 1.2),
    );

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: hasShadow
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.15 : 0.03),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: defaultBg,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: onTap != null
            ? InkWell(
                onTap: onTap,
                child: Padding(
                  padding: padding,
                  child: child,
                ),
              )
            : Padding(
                padding: padding,
                child: child,
              ),
      ),
    );
  }
}

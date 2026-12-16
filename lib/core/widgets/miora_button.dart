import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

enum MioraButtonVariant {
  primary,
  secondary,
  outline,
  ghost,
}

/// MioraButton offers modern pill/rounded buttons with smooth loading states,
/// icons, and primary/secondary variants.
class MioraButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool isTrailingIcon;
  final bool isLoading;
  final MioraButtonVariant variant;
  final double height;
  final double? width;
  final Color? customColor;

  const MioraButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isTrailingIcon = true,
    this.isLoading = false,
    this.variant = MioraButtonVariant.primary,
    this.height = 54,
    this.width,
    this.customColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final primaryBg = customColor ??
        (isDark ? AppColors.darkPrimary : AppColors.lightPrimary);
    final primaryFg = isDark ? const Color(0xFF0D241C) : Colors.white;

    final secondaryBg = isDark
        ? AppColors.darkSecondaryContainer
        : AppColors.lightSecondaryContainer;
    final secondaryFg = isDark
        ? AppColors.darkSecondary
        : AppColors.lightSecondary;

    Widget childContent;
    if (isLoading) {
      childContent = SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.5,
          color: variant == MioraButtonVariant.primary ? primaryFg : primaryBg,
        ),
      );
    } else {
      final List<Widget> children = [];
      if (icon != null && !isTrailingIcon) {
        children.add(Icon(icon, size: 20));
        children.add(const SizedBox(width: 8));
      }

      children.add(
        Text(
          label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.2,
            color: variant == MioraButtonVariant.primary
                ? primaryFg
                : (variant == MioraButtonVariant.secondary
                    ? secondaryFg
                    : (isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary)),
          ),
        ),
      );

      if (icon != null && isTrailingIcon) {
        children.add(const SizedBox(width: 8));
        children.add(
          Icon(
            icon,
            size: 20,
            color: variant == MioraButtonVariant.primary
                ? primaryFg
                : (variant == MioraButtonVariant.secondary
                    ? secondaryFg
                    : (isDark
                        ? AppColors.darkTextPrimary
                        : AppColors.lightTextPrimary)),
          ),
        );
      }

      childContent = Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: children,
      );
    }

    Widget buttonWidget;

    switch (variant) {
      case MioraButtonVariant.primary:
        buttonWidget = ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryBg,
            foregroundColor: primaryFg,
            elevation: 2,
            shadowColor: primaryBg.withValues(alpha: 0.3),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: childContent,
        );
        break;

      case MioraButtonVariant.secondary:
        buttonWidget = ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: secondaryBg,
            foregroundColor: secondaryFg,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: childContent,
        );
        break;

      case MioraButtonVariant.outline:
        buttonWidget = OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: primaryBg,
            side: BorderSide(
              color: isDark
                  ? AppColors.darkBorder
                  : AppColors.lightBorder,
              width: 1.5,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: childContent,
        );
        break;

      case MioraButtonVariant.ghost:
        buttonWidget = TextButton(
          onPressed: isLoading ? null : onPressed,
          style: TextButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
          child: childContent,
        );
        break;
    }

    return SizedBox(
      height: height,
      width: width ?? double.infinity,
      child: buttonWidget,
    );
  }
}

import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// ProfileAvatar displays the user's chosen avatar preset symbol in a layered soft circle.
class ProfileAvatar extends StatelessWidget {
  final String avatarPreset;
  final double size;
  final VoidCallback? onTap;
  final bool showEditBadge;

  const ProfileAvatar({
    super.key,
    required this.avatarPreset,
    this.size = 56,
    this.onTap,
    this.showEditBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final emoji = avatarPreset.split(' ').first;

    Widget avatarWidget = Stack(
      alignment: Alignment.center,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDark
                ? AppColors.darkPrimaryContainer
                : AppColors.lightPrimaryContainer,
            border: Border.all(
              color: isDark
                  ? AppColors.darkPrimary.withValues(alpha: 0.4)
                  : AppColors.lightPrimary.withValues(alpha: 0.3),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: (isDark ? Colors.black : AppColors.lightPrimary)
                    .withValues(alpha: 0.08),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Text(
              emoji,
              style: TextStyle(fontSize: size * 0.48),
            ),
          ),
        ),
        if (showEditBadge)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                shape: BoxShape.circle,
                border: Border.all(
                  color: isDark ? AppColors.darkSurface : Colors.white,
                  width: 2,
                ),
              ),
              child: Icon(
                Icons.edit_rounded,
                size: size * 0.22,
                color: isDark ? const Color(0xFF0D241C) : Colors.white,
              ),
            ),
          ),
      ],
    );

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        child: avatarWidget,
      );
    }

    return avatarWidget;
  }
}

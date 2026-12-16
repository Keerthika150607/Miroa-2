import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import 'name_screen.dart';

/// WelcomeScreen provides a warm, calming, and modern first impression for Miora.
/// Features a soothing breathing emblem, gentle entrance animations, clear privacy
/// reassurance, and a responsive layout designed for both mobile and web.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen>
    with TickerProviderStateMixin {
  late final AnimationController _entranceController;
  late final AnimationController _breatheController;

  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _breatheAnimation;

  @override
  void initState() {
    super.initState();

    // 1. One-time smooth entrance animation when screen opens
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutCubic,
      ),
    );

    // 2. Gentle continuous breathing animation for the central emblem (4-second cycle)
    _breatheController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat(reverse: true);

    _breatheAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(
        parent: _breatheController,
        curve: Curves.easeInOutSine,
      ),
    );

    // Start entrance animation
    _entranceController.forward();
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _breatheController.dispose();
    super.dispose();
  }

  void _navigateToNextScreen() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => const NameScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        // Soft modern background with subtle comforting ambient gradient
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: isDark
                ? [
                    const Color(0xFF161E1A),
                    const Color(0xFF111714),
                    const Color(0xFF0F1412),
                  ]
                : [
                    const Color(0xFFFDFBF7),
                    const Color(0xFFF7F3EB),
                    const Color(0xFFF0EBE0),
                  ],
          ),
        ),
        child: SafeArea(
          child: Center(
            // Responsive width constraint for tablets and web
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24.0,
                      vertical: 20.0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 12),

                        // ==========================================
                        // 1. TOP PILL: COMPANION TAG
                        // ==========================================
                        Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkPrimaryContainer.withValues(alpha: 0.6)
                                  : AppColors.lightPrimaryContainer.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: isDark
                                    ? AppColors.darkPrimary.withValues(alpha: 0.2)
                                    : AppColors.lightPrimary.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.eco_rounded,
                                  size: 15,
                                  color: isDark
                                      ? AppColors.darkPrimary
                                      : AppColors.lightPrimary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Your Private Emotional Companion',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: isDark
                                        ? AppColors.darkPrimary
                                        : AppColors.lightPrimary,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.3,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 28),

                        // ==========================================
                        // 2. BREATHING EMBLEM (WARM & CALMING VISUAL)
                        // ==========================================
                        Center(
                          child: AnimatedBuilder(
                            animation: _breatheAnimation,
                            builder: (context, child) {
                              return Transform.scale(
                                scale: _breatheAnimation.value,
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Outer ambient glow ring
                                    Container(
                                      width: 112,
                                      height: 112,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: (isDark
                                                ? AppColors.darkPrimary
                                                : AppColors.lightAccent)
                                            .withValues(alpha: 0.15),
                                      ),
                                    ),
                                    // Middle soft halo
                                    Container(
                                      width: 96,
                                      height: 96,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: (isDark
                                                ? AppColors.darkPrimaryContainer
                                                : AppColors.lightPrimaryContainer)
                                            .withValues(alpha: 0.8),
                                      ),
                                    ),
                                    // Core emblem container with soft shadow
                                    Container(
                                      width: 80,
                                      height: 80,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        gradient: LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: isDark
                                              ? [
                                                  const Color(0xFF285445),
                                                  const Color(0xFF1A382E),
                                                ]
                                              : [
                                                  const Color(0xFF3B7161),
                                                  const Color(0xFF2D5A4C),
                                                ],
                                        ),
                                        boxShadow: [
                                          BoxShadow(
                                            color: (isDark
                                                    ? Colors.black
                                                    : const Color(0xFF2D5A4C))
                                                .withValues(alpha: 0.2),
                                            blurRadius: 18,
                                            offset: const Offset(0, 8),
                                          ),
                                        ],
                                      ),
                                      child: const Center(
                                        child: Icon(
                                          Icons.spa_rounded,
                                          size: 40,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),

                        const SizedBox(height: 28),

                        // ==========================================
                        // 3. LARGE "WELCOME TO MIORA" HEADING
                        // ==========================================
                        Text(
                          'Welcome to ${AppConstants.appName}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineLarge?.copyWith(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.6,
                            height: 1.2,
                          ),
                        ),

                        const SizedBox(height: 12),

                        // ==========================================
                        // 4. SHORT CALMING MESSAGE
                        // ==========================================
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12.0),
                          child: Text(
                            'A safe, private space to express your feelings, reflect without judgment, and care for your emotional well-being at your own pace.',
                            textAlign: TextAlign.center,
                            style: theme.textTheme.bodyLarge?.copyWith(
                              color: isDark
                                  ? AppColors.darkTextSecondary
                                  : AppColors.lightTextSecondary,
                              height: 1.55,
                              fontSize: 15,
                            ),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // ==========================================
                        // 5. ROUNDED REASSURANCE HIGHLIGHTS CARD
                        // ==========================================
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkCard.withValues(alpha: 0.8)
                                : Colors.white.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.darkBorder.withValues(alpha: 0.6)
                                  : AppColors.lightBorder.withValues(alpha: 0.8),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Column(
                            children: [
                              _buildFeatureRow(
                                context,
                                icon: Icons.favorite_outline_rounded,
                                iconColor: isDark
                                    ? AppColors.darkAccent
                                    : AppColors.lightAccent,
                                title: 'Safe & Compassionate',
                                description:
                                    'Share your authentic feelings in a warm, judgment-free environment.',
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12.0),
                                child: Divider(
                                  height: 1,
                                  color: isDark
                                      ? AppColors.darkBorder.withValues(alpha: 0.4)
                                      : AppColors.lightBorder.withValues(alpha: 0.6),
                                ),
                              ),
                              _buildFeatureRow(
                                context,
                                icon: Icons.shield_outlined,
                                iconColor: isDark
                                    ? AppColors.darkPrimary
                                    : AppColors.lightPrimary,
                                title: 'Private & Local-First',
                                description:
                                    'Your profile, journal, and reflections belong entirely to you.',
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 28),

                        // ==========================================
                        // 6. PROMINENT "GET STARTED" BUTTON
                        // ==========================================
                        ElevatedButton(
                          onPressed: _navigateToNextScreen,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isDark
                                ? AppColors.darkAccent
                                : AppColors.lightAccent,
                            foregroundColor: isDark
                                ? const Color(0xFF2D120A)
                                : Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            elevation: 3,
                            shadowColor: (isDark
                                    ? AppColors.darkAccent
                                    : AppColors.lightAccent)
                                .withValues(alpha: 0.35),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Get Started',
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.2,
                                ),
                              ),
                              SizedBox(width: 10),
                              Icon(
                                Icons.arrow_forward_rounded,
                                size: 20,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 16),

                        // ==========================================
                        // 7. SMALL PRIVACY MESSAGE
                        // ==========================================
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 15,
                              color: isDark
                                  ? AppColors.darkTextTertiary
                                  : AppColors.lightTextTertiary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'Your space. Your feelings. Your privacy.',
                                textAlign: TextAlign.center,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // ==========================================
                        // 8. HONEST AI & MEDICAL DISCLAIMER
                        // ==========================================
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkSurface.withValues(alpha: 0.6)
                                : AppColors.lightCard.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: isDark
                                  ? AppColors.darkBorder.withValues(alpha: 0.4)
                                  : AppColors.lightBorder.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(
                                Icons.info_outline_rounded,
                                size: 18,
                                color: isDark
                                    ? AppColors.darkTextTertiary
                                    : AppColors.lightTextTertiary,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  'Miora is an AI companion for emotional reflection. It does not provide medical treatment or replace licensed therapists.',
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontSize: 12,
                                    height: 1.4,
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 12),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Helper widget to build clean, accessible feature rows with iconography
  Widget _buildFeatureRow(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            size: 20,
            color: iconColor,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: isDark
                      ? AppColors.darkTextPrimary
                      : AppColors.lightTextPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: isDark
                      ? AppColors.darkTextSecondary
                      : AppColors.lightTextSecondary,
                  height: 1.4,
                  fontSize: 12.5,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

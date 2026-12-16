import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/miora_button.dart';
import '../../core/widgets/miora_card.dart';
import '../../models/user_profile.dart';
import '../../services/storage_service.dart';
import '../navigation/main_nav_shell.dart';

/// RecoveryCodeScreen displays the one-time 12-character emergency recovery key.
/// Requires the user to confirm they have copied or recorded it before entering Miora.
class RecoveryCodeScreen extends StatefulWidget {
  final String recoveryCode;
  final UserProfile userProfile;

  const RecoveryCodeScreen({
    super.key,
    required this.recoveryCode,
    required this.userProfile,
  });

  @override
  State<RecoveryCodeScreen> createState() => _RecoveryCodeScreenState();
}

class _RecoveryCodeScreenState extends State<RecoveryCodeScreen> {
  bool _hasSavedCode = false;
  bool _isCopied = false;

  Future<void> _copyToClipboard() async {
    await Clipboard.setData(ClipboardData(text: widget.recoveryCode));
    setState(() {
      _isCopied = true;
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Recovery key copied to clipboard!'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _completeSetup() async {
    final storageService = await StorageService.init();

    // Mark user profile as setup complete
    final completedProfile = widget.userProfile.copyWith(isSetupComplete: true);
    await storageService.saveUserProfile(completedProfile);
    await storageService.setOnboardingCompleted(true);

    if (!mounted) return;

    // Navigate to Main Navigation Shell and clear onboarding stack
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (context) => MainNavShell(userProfile: completedProfile),
      ),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),

                  // Key Emblem
                  Center(
                    child: Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkAccentContainer
                            : AppColors.lightAccentContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: Icon(
                          Icons.vpn_key_rounded,
                          size: 38,
                          color: isDark ? AppColors.darkAccent : AppColors.lightAccent,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Title
                  Text(
                    'Save Your Recovery Key',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Subtitle
                  Text(
                    'This 12-character key is the ONLY way to regain access to your sanctuary if you forget your primary passcode.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Recovery Code Card
                  MioraCard(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      children: [
                        Text(
                          'ONE-TIME RECOVERY KEY',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        SelectableText(
                          widget.recoveryCode,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2.2,
                            color: isDark
                                ? AppColors.darkPrimary
                                : AppColors.lightPrimary,
                            fontFamily: 'monospace',
                          ),
                        ),
                        const SizedBox(height: 16),
                        MioraButton(
                          label: _isCopied ? 'Key Copied!' : 'Copy Key to Clipboard',
                          icon: _isCopied ? Icons.check_rounded : Icons.copy_rounded,
                          variant: MioraButtonVariant.secondary,
                          height: 44,
                          onPressed: _copyToClipboard,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Privacy / Warning Callout
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.darkSurface
                          : AppColors.lightCard,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: theme.colorScheme.outline.withValues(alpha: 0.4),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.security_rounded,
                          color: AppColors.warning,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Store this key in a secure notes app or password manager. For zero-knowledge privacy, Miora stores only a salted hash.',
                            style: theme.textTheme.bodySmall?.copyWith(
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Checkbox Confirmation Card
                  MioraCard(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: CheckboxListTile(
                      value: _hasSavedCode,
                      onChanged: (val) {
                        setState(() {
                          _hasSavedCode = val ?? false;
                        });
                      },
                      title: const Text(
                        'I have copied or written down my recovery key safely.',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600),
                      ),
                      controlAffinity: ListTileControlAffinity.leading,
                    ),
                  ),

                  const SizedBox(height: 28),

                  // Complete Onboarding Button
                  MioraButton(
                    label: 'Enter Miora Sanctuary',
                    icon: Icons.check_circle_rounded,
                    onPressed: _hasSavedCode ? _completeSetup : null,
                  ),

                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

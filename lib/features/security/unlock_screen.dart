import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/sanctuary_background.dart';
import '../../models/user_profile.dart';
import '../../services/biometric_service.dart';
import '../../services/security_service.dart';
import '../../services/storage_service.dart';
import '../navigation/main_nav_shell.dart';
import 'recovery_screen.dart';

/// UnlockScreen is the primary authentication gatekeeper shown when launching Miora.
/// Supports PIN, Password, 3x3 Pattern, Biometrics, Failed Attempts Backoff,
/// and Emergency Recovery.
class UnlockScreen extends StatefulWidget {
  final UserProfile? userProfile;

  const UnlockScreen({super.key, this.userProfile});

  @override
  State<UnlockScreen> createState() => _UnlockScreenState();
}

class _UnlockScreenState extends State<UnlockScreen>
    with SingleTickerProviderStateMixin {
  final SecurityService _securityService = SecurityService();
  final BiometricService _biometricService = BiometricService();

  late final AnimationController _breatheController;
  late final Animation<double> _breatheAnimation;

  UserProfile? _userProfile;
  LockType _lockType = LockType.pin;
  bool _isLoading = true;
  bool _isBiometricEnabled = false;

  // Controllers / Input State
  final TextEditingController _passwordController = TextEditingController();
  bool _obscurePassword = true;
  String _enteredPin = '';
  List<int> _enteredPattern = [];

  // Lockout & Error State
  String? _errorMessage;
  int _lockoutSeconds = 0;
  Timer? _lockoutTimer;

  @override
  void initState() {
    super.initState();

    _breatheController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3000),
    )..repeat(reverse: true);

    _breatheAnimation = Tween<double>(begin: 1.0, end: 1.07).animate(
      CurvedAnimation(parent: _breatheController, curve: Curves.easeInOutSine),
    );

    _initializeUnlockState();
  }

  @override
  void dispose() {
    _breatheController.dispose();
    _lockoutTimer?.cancel();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _initializeUnlockState() async {
    // 1. Load user profile
    if (widget.userProfile != null) {
      _userProfile = widget.userProfile;
    } else {
      final storage = await StorageService.init();
      _userProfile = storage.loadUserProfile();
    }

    // 2. Load configured lock type
    final configuredType = await _securityService.getLockType();
    _lockType = configuredType ?? LockType.pin;

    // 3. Check biometric availability
    final bioEnabled = await _biometricService.isBiometricEnabled();
    final bioAvailable = await _biometricService.isBiometricAvailable();
    _isBiometricEnabled = bioEnabled && bioAvailable;

    // 4. Check lockout state
    final remainingLockout = await _securityService
        .getRemainingLockoutSeconds();
    if (remainingLockout > 0) {
      _startLockoutCountdown(remainingLockout);
    }

    setState(() => _isLoading = false);

    // Auto-prompt biometrics if available and not locked out
    if (_isBiometricEnabled && remainingLockout == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _authenticateBiometric(isAutoPrompt: true);
      });
    }
  }

  void _startLockoutCountdown(int seconds) {
    _lockoutTimer?.cancel();
    setState(() {
      _lockoutSeconds = seconds;
      _errorMessage = 'Too many failed attempts. Please wait for the timer.';
    });

    _lockoutTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_lockoutSeconds <= 1) {
        timer.cancel();
        setState(() {
          _lockoutSeconds = 0;
          _errorMessage = null;
        });
      } else {
        setState(() {
          _lockoutSeconds--;
        });
      }
    });
  }

  // =========================================================================
  // AUTHENTICATION LOGIC
  // =========================================================================

  Future<void> _verifySecret(String secret) async {
    if (_lockoutSeconds > 0) return;

    final isValid = await _securityService.verifyLockSecret(secret);

    if (isValid) {
      await _onAuthSuccess();
    } else {
      final lockout = await _securityService.recordFailedAttempt();
      if (lockout > 0) {
        _startLockoutCountdown(lockout);
      } else {
        final failedCount = await _securityService.getFailedAttempts();
        final attemptsRemaining = 5 - failedCount;
        setState(() {
          _errorMessage = attemptsRemaining > 0
              ? 'Incorrect credentials ($attemptsRemaining attempts remaining).'
              : 'Incorrect credentials.';
          _enteredPin = '';
          _enteredPattern = [];
          _passwordController.clear();
        });
      }
    }
  }

  Future<void> _authenticateBiometric({bool isAutoPrompt = false}) async {
    if (_lockoutSeconds > 0) return;

    final success = await _biometricService.authenticate();
    if (success) {
      await _onAuthSuccess();
    } else if (!isAutoPrompt && mounted) {
      setState(() {
        _errorMessage =
            'Biometric verification was not completed. Enter your ${_lockType.name.toUpperCase()} to unlock.';
      });
    }
  }

  Future<void> _onAuthSuccess() async {
    await _securityService.resetFailedAttempts();

    final storage = await StorageService.init();
    final profile = _userProfile ?? storage.loadUserProfile();

    if (!mounted) return;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (context) => MainNavShell(userProfile: profile),
      ),
    );
  }

  Future<void> _onPinDigitPressed(String digit) async {
    if (_lockoutSeconds > 0 || _enteredPin.length >= 6) return;

    final newPin = _enteredPin + digit;
    setState(() {
      _enteredPin = newPin;
      _errorMessage = null;
    });

    // Verify when 4, 5, or 6 digits entered
    if (newPin.length >= 4) {
      final isValid = await _securityService.verifyLockSecret(newPin);
      if (isValid) {
        await _onAuthSuccess();
      } else if (newPin.length == 6) {
        await _verifySecret(newPin);
      }
    }
  }

  void _onPinBackspace() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
        _errorMessage = null;
      });
    }
  }

  void _onPinClear() {
    setState(() {
      _enteredPin = '';
      _errorMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final userName = _userProfile?.name.isNotEmpty == true
        ? _userProfile!.name
        : 'Welcome back';

    return SanctuaryBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(
                  horizontal: 24.0,
                  vertical: 20.0,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 10),

                    // ==========================================
                    // 1. EMBLEM & USER AVATAR
                    // ==========================================
                    Center(
                      child: AnimatedBuilder(
                        animation: _breatheAnimation,
                        builder: (context, child) {
                          return Transform.scale(
                            scale: _breatheAnimation.value,
                            child: Container(
                              width: 84,
                              height: 84,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color:
                                    (isDark
                                            ? AppColors.darkPrimary
                                            : AppColors.lightPrimary)
                                        .withValues(alpha: 0.15),
                              ),
                              child: Center(
                                child: Container(
                                  width: 68,
                                  height: 68,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(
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
                                        color:
                                            (isDark
                                                    ? Colors.black
                                                    : const Color(0xFF2D5A4C))
                                                .withValues(alpha: 0.2),
                                        blurRadius: 14,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Center(
                                    child: _userProfile?.avatarPreset != null
                                        ? Text(
                                            _userProfile!.avatarPreset
                                                .split(' ')
                                                .first,
                                            style: const TextStyle(
                                              fontSize: 30,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.lock_rounded,
                                            color: Colors.white,
                                            size: 32,
                                          ),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 20),

                    // ==========================================
                    // 2. GREETING & TITLE
                    // ==========================================
                    Text(
                      'Welcome back, $userName',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      'Enter your ${_lockType.name.toUpperCase()} to unlock your sanctuary',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: isDark
                            ? AppColors.darkTextSecondary
                            : AppColors.lightTextSecondary,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // ==========================================
                    // 3. LOCKOUT BANNER (IF ACTIVE)
                    // ==========================================
                    if (_lockoutSeconds > 0) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.timer_outlined,
                              color: AppColors.error,
                              size: 22,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              'Locked for security: ${_lockoutSeconds}s remaining',
                              style: const TextStyle(
                                color: AppColors.error,
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                    ],

                    // ==========================================
                    // 4. ERROR MESSAGE (IF ANY)
                    // ==========================================
                    if (_errorMessage != null && _lockoutSeconds == 0) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppColors.error.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline_rounded,
                              color: AppColors.error,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _errorMessage!,
                                style: const TextStyle(
                                  color: AppColors.error,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                    ],

                    // ==========================================
                    // 5. INPUT UI ACCORDING TO LOCK TYPE
                    // ==========================================
                    if (_lockType == LockType.pin) ...[
                      _buildPinInterface(theme, isDark),
                    ] else if (_lockType == LockType.password) ...[
                      _buildPasswordInterface(theme, isDark),
                    ] else ...[
                      _buildPatternInterface(theme, isDark),
                    ],

                    const SizedBox(height: 20),

                    // ==========================================
                    // 6. BIOMETRIC BUTTON (IF ENABLED)
                    // ==========================================
                    if (_isBiometricEnabled && _lockoutSeconds == 0) ...[
                      Center(
                        child: IconButton.filledTonal(
                          onPressed: () =>
                              _authenticateBiometric(isAutoPrompt: false),
                          iconSize: 32,
                          padding: const EdgeInsets.all(16),
                          tooltip: 'Unlock with Biometrics',
                          icon: const Icon(Icons.fingerprint_rounded),
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // ==========================================
                    // 7. FORGOT LOCK & RECOVERY ACTION
                    // ==========================================
                    Center(
                      child: TextButton.icon(
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (context) =>
                                  RecoveryScreen(userProfile: _userProfile),
                            ),
                          );
                        },
                        icon: const Icon(Icons.help_outline_rounded, size: 16),
                        label: const Text(
                          'Forgot PIN / Password? Recover via Hobbies',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // PIN KEYPAD INTERFACE
  // =========================================================================
  Widget _buildPinInterface(ThemeData theme, bool isDark) {
    return Column(
      children: [
        // PIN Dots indicator
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(6, (index) {
            final isFilled = index < _enteredPin.length;
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 8),
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isFilled
                    ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                    : Colors.transparent,
                border: Border.all(
                  color: isDark
                      ? AppColors.darkPrimary
                      : AppColors.lightPrimary,
                  width: 2,
                ),
              ),
            );
          }),
        ),

        const SizedBox(height: 28),

        // 3x4 Number Keypad
        Container(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            children: [
              _buildKeypadRow(['1', '2', '3'], isDark),
              const SizedBox(height: 14),
              _buildKeypadRow(['4', '5', '6'], isDark),
              const SizedBox(height: 14),
              _buildKeypadRow(['7', '8', '9'], isDark),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Clear Button
                  _buildKeypadActionButton(
                    icon: Icons.clear_rounded,
                    onTap: _onPinClear,
                    isDark: isDark,
                  ),
                  // Zero Button
                  _buildKeypadNumberButton('0', isDark),
                  // Backspace Button
                  _buildKeypadActionButton(
                    icon: Icons.backspace_outlined,
                    onTap: _onPinBackspace,
                    isDark: isDark,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKeypadRow(List<String> digits, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: digits
          .map((digit) => _buildKeypadNumberButton(digit, isDark))
          .toList(),
    );
  }

  Widget _buildKeypadNumberButton(String digit, bool isDark) {
    return InkWell(
      onTap: _lockoutSeconds > 0 ? null : () => _onPinDigitPressed(digit),
      borderRadius: BorderRadius.circular(35),
      child: Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: isDark
              ? AppColors.darkCard.withValues(alpha: 0.9)
              : Colors.white.withValues(alpha: 0.9),
          border: Border.all(
            color: isDark
                ? AppColors.darkBorder.withValues(alpha: 0.4)
                : AppColors.lightBorder.withValues(alpha: 0.6),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Center(
          child: Text(
            digit,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadActionButton({
    required IconData icon,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return InkWell(
      onTap: _lockoutSeconds > 0 ? null : onTap,
      borderRadius: BorderRadius.circular(35),
      child: Container(
        width: 68,
        height: 68,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.transparent,
        ),
        child: Center(
          child: Icon(
            icon,
            size: 22,
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // PASSWORD INTERFACE
  // =========================================================================
  Widget _buildPasswordInterface(ThemeData theme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          enabled: _lockoutSeconds == 0,
          decoration: InputDecoration(
            labelText: 'Password',
            prefixIcon: const Icon(Icons.lock_outline_rounded),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
          onSubmitted: (val) => _verifySecret(val.trim()),
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: _lockoutSeconds > 0
              ? null
              : () => _verifySecret(_passwordController.text.trim()),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('Unlock Miora'),
              SizedBox(width: 8),
              Icon(Icons.lock_open_rounded, size: 20),
            ],
          ),
        ),
      ],
    );
  }

  // =========================================================================
  // PATTERN INTERFACE
  // =========================================================================
  Widget _buildPatternInterface(ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Draw your pattern (${_enteredPattern.length} dots)',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextButton(
                onPressed: () => setState(() => _enteredPattern = []),
                child: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 9,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 1.3,
            ),
            itemBuilder: (context, index) {
              final dotNumber = index + 1;
              final isTapped = _enteredPattern.contains(dotNumber);
              final order = _enteredPattern.indexOf(dotNumber) + 1;

              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _lockoutSeconds > 0
                    ? null
                    : () {
                        if (!_enteredPattern.contains(dotNumber)) {
                          setState(() {
                            _enteredPattern.add(dotNumber);
                          });
                        }
                      },
                child: Container(
                  decoration: BoxDecoration(
                    color: isTapped
                        ? (isDark
                              ? AppColors.darkPrimary
                              : AppColors.lightPrimary)
                        : (isDark
                              ? AppColors.darkSurface
                              : AppColors.lightSurface),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isTapped
                          ? (isDark
                                ? AppColors.darkPrimary
                                : AppColors.lightPrimary)
                          : (isDark
                                ? AppColors.darkBorder
                                : AppColors.lightBorder),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: isTapped
                        ? Text(
                            '$order',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 18,
                            ),
                          )
                        : Container(
                            width: 12,
                            height: 12,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.darkTextTertiary
                                  : AppColors.lightTextTertiary,
                              shape: BoxShape.circle,
                            ),
                          ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: (_lockoutSeconds > 0 || _enteredPattern.length < 4)
                ? null
                : () => _verifySecret(_enteredPattern.join('-')),
            child: const Text('Unlock with Pattern'),
          ),
        ],
      ),
    );
  }
}

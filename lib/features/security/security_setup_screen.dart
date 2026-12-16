import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';
import '../../core/security/hash_helper.dart';
import '../../core/theme/app_colors.dart';
import '../../models/user_profile.dart';
import '../../services/biometric_service.dart';
import '../../services/security_service.dart';
import '../../services/storage_service.dart';
import '../navigation/main_nav_shell.dart';

/// SecuritySetupScreen allows the user to configure their primary lock:
/// PIN, Password, or a 3x3 Pattern.
/// It includes strength hints, confirmation step, and salted hash generation.
class SecuritySetupScreen extends StatefulWidget {
  final UserProfile pendingProfile;

  const SecuritySetupScreen({super.key, required this.pendingProfile});

  @override
  State<SecuritySetupScreen> createState() => _SecuritySetupScreenState();
}

class _SecuritySetupScreenState extends State<SecuritySetupScreen> {
  final BiometricService _biometricService = BiometricService();
  LockType _selectedLockType = LockType.pin;

  // Controllers for PIN and Password
  final TextEditingController _primaryController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  bool _obscurePrimary = true;
  bool _obscureConfirm = true;

  // State for Pattern Lock (list of dot indices 1-9)
  List<int> _patternPrimary = [];
  List<int> _patternConfirm = [];
  bool _isPatternConfirming = false;

  bool _enableBiometrics = false;
  bool _isBiometricAvailable = false;
  String? _errorMessage;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    final available = await _biometricService.isBiometricAvailable();
    if (mounted) {
      setState(() {
        _isBiometricAvailable = available;
      });
    }
  }

  @override
  void dispose() {
    _primaryController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _onLockTypeChanged(LockType type) {
    setState(() {
      _selectedLockType = type;
      _primaryController.clear();
      _confirmController.clear();
      _patternPrimary = [];
      _patternConfirm = [];
      _isPatternConfirming = false;
      _errorMessage = null;
    });
  }

  /// Evaluates strength hints for the current input
  String? get _strengthHint {
    if (_selectedLockType == LockType.pin) {
      final pin = _primaryController.text;
      if (pin.isEmpty) return 'Enter a 4 to 6 digit numeric PIN.';
      if (pin.length < 4) return 'PIN must be at least 4 digits.';
      if (RegExp(r'^(\d)\1+$').hasMatch(pin)) {
        return 'Avoid repeating the same digit (e.g. 1111).';
      }
      return 'Good PIN strength.';
    } else if (_selectedLockType == LockType.password) {
      final pass = _primaryController.text;
      if (pass.isEmpty) return 'Enter a password (min 6 characters).';
      if (pass.length < 6) return 'Password too short (minimum 6 chars).';
      final hasLetters = RegExp(r'[a-zA-Z]').hasMatch(pass);
      final hasNumbers = RegExp(r'[0-9]').hasMatch(pass);
      if (!hasLetters || !hasNumbers) {
        return 'Recommended: Combine letters and numbers.';
      }
      return 'Strong password.';
    } else {
      if (!_isPatternConfirming) {
        if (_patternPrimary.length < 4) {
          return 'Connect at least 4 dots for your pattern.';
        }
        return 'Pattern recorded. Now confirm below.';
      } else {
        return 'Re-enter the exact same pattern to confirm.';
      }
    }
  }

  /// Validates and saves the chosen lock, generates recovery code, and proceeds
  Future<void> _submitSecuritySetup() async {
    setState(() {
      _errorMessage = null;
    });

    String secretToSave = '';

    if (_selectedLockType == LockType.pin ||
        _selectedLockType == LockType.password) {
      final secret = _primaryController.text.trim();
      final confirm = _confirmController.text.trim();

      if (_selectedLockType == LockType.pin &&
          (secret.length < 4 || secret.length > 6)) {
        setState(() => _errorMessage = 'PIN must be between 4 and 6 digits.');
        return;
      }
      if (_selectedLockType == LockType.password && secret.length < 6) {
        setState(
          () => _errorMessage = 'Password must be at least 6 characters.',
        );
        return;
      }
      if (secret != confirm) {
        setState(
          () => _errorMessage = 'Confirmation does not match. Please re-check.',
        );
        return;
      }

      secretToSave = secret;
    } else {
      // Pattern Lock validation
      if (_patternPrimary.length < 4) {
        setState(() => _errorMessage = 'Pattern must have at least 4 dots.');
        return;
      }
      if (_patternConfirm.isEmpty) {
        setState(
          () => _errorMessage = 'Please draw the pattern again to confirm.',
        );
        return;
      }
      if (_patternPrimary.join('-') != _patternConfirm.join('-')) {
        setState(() {
          _errorMessage = 'Patterns do not match. Resetting confirmation.';
          _patternConfirm = [];
        });
        return;
      }

      secretToSave = _patternPrimary.join('-');
    }

    setState(() => _isLoading = true);

    try {
      final securityService = SecurityService();
      final storageService = await StorageService.init();

      // 1. Save primary lock as salted hash
      await securityService.savePrimaryLock(
        lockType: _selectedLockType,
        secret: secretToSave,
      );

      // 2. Generate a 12-character one-time recovery code
      final recoveryCode = HashHelper.generateRecoveryCode();

      // 3. Save recovery code as salted hash
      await securityService.saveRecoveryCode(recoveryCode);

      // 4. Save biometric setting
      if (_enableBiometrics) {
        await securityService.setBiometricEnabled(true);
      }

      // 5. Complete setup and save user profile locally
      final completedProfile = widget.pendingProfile.copyWith(
        isSetupComplete: true,
      );
      await storageService.saveUserProfile(completedProfile);
      await storageService.setOnboardingCompleted(true);

      if (!mounted) return;

      // 6. Navigate directly to Miora Sanctuary (MainNavShell)
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => MainNavShell(userProfile: completedProfile),
        ),
        (route) => false,
      );
    } catch (e) {
      setState(() {
        _errorMessage =
            'An error occurred while saving security setup. Please try again.';
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Step indicator
              Text(
                'Step 4 of 4: Security Setup',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: isDark
                      ? AppColors.darkPrimary
                      : AppColors.lightPrimary,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 12),

              // Title
              Text(
                'Secure your space',
                style: theme.textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),

              // Subtitle
              Text(
                'Choose your primary lock to protect your thoughts. Miora encrypts your credentials with salted hashing.',
                style: theme.textTheme.bodyMedium,
              ),

              const SizedBox(height: 24),

              // Lock Type Segmented Control
              Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : AppColors.lightCard,
                  borderRadius: BorderRadius.circular(16),
                ),
                padding: const EdgeInsets.all(4),
                child: Row(
                  children: LockType.values.map((type) {
                    final isSelected = _selectedLockType == type;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => _onLockTypeChanged(type),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? (isDark
                                      ? AppColors.darkSurface
                                      : AppColors.lightSurface)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(12),
                            boxShadow: isSelected
                                ? [
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.06,
                                      ),
                                      blurRadius: 6,
                                      offset: const Offset(0, 2),
                                    ),
                                  ]
                                : null,
                          ),
                          child: Text(
                            type == LockType.pin
                                ? 'PIN'
                                : type == LockType.password
                                ? 'Password'
                                : 'Pattern',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? (isDark
                                        ? AppColors.darkTextPrimary
                                        : AppColors.lightTextPrimary)
                                  : (isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 24),

              // ==========================================
              // DYNAMIC FORM ACCORDING TO LOCK TYPE
              // ==========================================
              if (_selectedLockType == LockType.pin) ...[
                // PIN Input
                TextField(
                  controller: _primaryController,
                  keyboardType: TextInputType.number,
                  obscureText: _obscurePrimary,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: 'Enter 4-6 Digit PIN',
                    prefixIcon: const Icon(Icons.pin_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePrimary
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePrimary = !_obscurePrimary),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 16),
                // Confirm PIN Input
                TextField(
                  controller: _confirmController,
                  keyboardType: TextInputType.number,
                  obscureText: _obscureConfirm,
                  maxLength: 6,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: 'Confirm PIN',
                    prefixIcon: const Icon(Icons.check_circle_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ] else if (_selectedLockType == LockType.password) ...[
                // Password Input
                TextField(
                  controller: _primaryController,
                  obscureText: _obscurePrimary,
                  decoration: InputDecoration(
                    labelText: 'Enter Password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePrimary
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscurePrimary = !_obscurePrimary),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 16),
                // Confirm Password Input
                TextField(
                  controller: _confirmController,
                  obscureText: _obscureConfirm,
                  decoration: InputDecoration(
                    labelText: 'Confirm Password',
                    prefixIcon: const Icon(Icons.check_circle_outline_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirm
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                      onPressed: () =>
                          setState(() => _obscureConfirm = !_obscureConfirm),
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ] else ...[
                // ==========================================
                // 3x3 PATTERN LOCK INTERFACE
                // ==========================================
                _buildPatternGrid(theme, isDark),
              ],

              const SizedBox(height: 12),

              // Strength hint
              if (_strengthHint != null)
                Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline_rounded,
                      size: 18,
                      color: isDark
                          ? AppColors.darkPrimary
                          : AppColors.lightPrimary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _strengthHint!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: isDark
                              ? AppColors.darkPrimary
                              : AppColors.lightPrimary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),

              // Error Message
              if (_errorMessage != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.error.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.error.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        color: AppColors.error,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Biometric Unlock Option
              Container(
                decoration: BoxDecoration(
                  color: isDark ? AppColors.darkCard : AppColors.lightCard,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: SwitchListTile(
                  value: _enableBiometrics && _isBiometricAvailable,
                  onChanged: _isBiometricAvailable
                      ? (val) async {
                          if (val) {
                            final verified = await _biometricService
                                .authenticate(
                                  reason: 'Verify fingerprint to enable biometric unlock',
                                );
                            if (mounted) {
                              setState(() => _enableBiometrics = verified);
                            }
                          } else {
                            setState(() => _enableBiometrics = false);
                          }
                        }
                      : null,
                  title: const Text(
                    'Enable Biometric Unlock',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    _isBiometricAvailable
                        ? 'Use fingerprint or Face ID for fast, private access.'
                        : 'Biometric sensor unavailable or no fingerprint enrolled on this device.',
                    style: const TextStyle(fontSize: 12),
                  ),
                  secondary: Icon(
                    Icons.fingerprint_rounded,
                    color: isDark
                        ? AppColors.darkPrimary
                        : AppColors.lightPrimary,
                  ),
                ),
              ),

              const SizedBox(height: 28),

              // Setup Lock & Proceed Button
              ElevatedButton(
                onPressed: _isLoading ? null : _submitSecuritySetup,
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Set Up Lock & Continue'),
                          SizedBox(width: 8),
                          Icon(Icons.arrow_forward_rounded, size: 20),
                        ],
                      ),
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds the 3x3 interactive Pattern grid
  Widget _buildPatternGrid(ThemeData theme, bool isDark) {
    final activeList = _isPatternConfirming ? _patternConfirm : _patternPrimary;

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
                _isPatternConfirming
                    ? 'Confirm Pattern (Draw Again)'
                    : 'Draw Pattern (Min 4 dots)',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              TextButton(
                onPressed: () {
                  setState(() {
                    if (_isPatternConfirming) {
                      _patternConfirm = [];
                    } else {
                      _patternPrimary = [];
                    }
                  });
                },
                child: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 3x3 Grid
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 9,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 1.3,
            ),
            itemBuilder: (context, index) {
              final dotNumber = index + 1;
              final isTapped = activeList.contains(dotNumber);
              final order = activeList.indexOf(dotNumber) + 1;

              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  if (!activeList.contains(dotNumber)) {
                    setState(() {
                      activeList.add(dotNumber);
                      if (!_isPatternConfirming && activeList.length >= 4) {
                        // User finished initial pattern, allow moving to confirm
                      }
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
          const SizedBox(height: 12),
          if (!_isPatternConfirming && _patternPrimary.length >= 4)
            OutlinedButton(
              onPressed: () {
                setState(() {
                  _isPatternConfirming = true;
                  _errorMessage = null;
                });
              },
              child: const Text('Next: Confirm this Pattern'),
            ),
          if (_isPatternConfirming)
            TextButton(
              onPressed: () {
                setState(() {
                  _isPatternConfirming = false;
                  _patternConfirm = [];
                });
              },
              child: const Text('Change Initial Pattern'),
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/constants/app_constants.dart';
import '../../core/security/hash_helper.dart';
import '../../core/theme/app_colors.dart';
import '../../models/user_profile.dart';
import '../../services/security_service.dart';
import '../../services/storage_service.dart';
import '../navigation/main_nav_shell.dart';

/// RecoveryScreen allows users to regain access if they forgot their PIN, Password, or Pattern
/// by answering their security question (selecting their chosen hobbies) or verifying their recovery code.
///
/// CRITICAL: Restores access without losing user profile or journal data!
class RecoveryScreen extends StatefulWidget {
  final UserProfile? userProfile;

  const RecoveryScreen({
    super.key,
    this.userProfile,
  });

  @override
  State<RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<RecoveryScreen> {
  final SecurityService _securityService = SecurityService();
  final TextEditingController _recoveryInputController = TextEditingController();

  UserProfile? _profile;
  bool _isLoading = true;

  // Recovery method: 0 = Hobbies (Security Question), 1 = Recovery Code
  int _recoveryMethodTab = 0;
  final Set<String> _selectedHobbies = {};
  late List<String> _availableHobbies;

  // Verification state: false = entering recovery, true = resetting primary lock
  bool _isVerified = false;
  String? _errorMessage;
  bool _isSubmitting = false;

  // New Lock State
  LockType _selectedLockType = LockType.pin;
  final TextEditingController _newSecretController = TextEditingController();
  final TextEditingController _confirmSecretController = TextEditingController();
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  // Pattern Lock State
  List<int> _patternPrimary = [];
  List<int> _patternConfirm = [];
  bool _isPatternConfirming = false;

  @override
  void initState() {
    super.initState();
    _loadProfileData();
  }

  Future<void> _loadProfileData() async {
    if (widget.userProfile != null) {
      _profile = widget.userProfile;
    } else {
      final storage = await StorageService.init();
      _profile = storage.loadUserProfile();
    }

    final allHobbiesSet = <String>{...AppConstants.defaultHobbies};
    if (_profile != null && _profile!.hobbies.isNotEmpty) {
      allHobbiesSet.addAll(_profile!.hobbies);
    }

    setState(() {
      _availableHobbies = allHobbiesSet.toList();
      _isLoading = false;
    });
  }

  @override
  void dispose() {
    _recoveryInputController.dispose();
    _newSecretController.dispose();
    _confirmSecretController.dispose();
    super.dispose();
  }

  void _toggleHobby(String hobby) {
    setState(() {
      if (_selectedHobbies.contains(hobby)) {
        _selectedHobbies.remove(hobby);
      } else {
        _selectedHobbies.add(hobby);
      }
      _errorMessage = null;
    });
  }

  void _verifyByHobbies() {
    if (_selectedHobbies.isEmpty) {
      setState(() => _errorMessage = 'Please select at least one hobby you chose during setup.');
      return;
    }

    final profileHobbies = _profile?.hobbies ?? [];
    final isMatch = _securityService.verifyHobbies(
      _selectedHobbies.toList(),
      profileHobbies,
    );

    if (isMatch) {
      setState(() {
        _isVerified = true;
        _errorMessage = null;
      });
    } else {
      setState(() {
        _errorMessage = 'Those interests do not match your saved profile. Please choose the hobbies you picked during onboarding.';
      });
    }
  }

  Future<void> _verifyByCode() async {
    final input = _recoveryInputController.text.trim();
    if (input.isEmpty) {
      setState(() => _errorMessage = 'Please enter your recovery code.');
      return;
    }

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    final isValid = await _securityService.verifyRecoveryCode(input);

    setState(() {
      _isSubmitting = false;
      if (isValid) {
        _isVerified = true;
        _errorMessage = null;
      } else {
        _errorMessage = 'Invalid recovery code. Please check and try again.';
      }
    });
  }

  Future<void> _submitNewLock() async {
    setState(() => _errorMessage = null);

    String secretToSave = '';

    if (_selectedLockType == LockType.pin || _selectedLockType == LockType.password) {
      final secret = _newSecretController.text.trim();
      final confirm = _confirmSecretController.text.trim();

      if (_selectedLockType == LockType.pin && (secret.length < 4 || secret.length > 6)) {
        setState(() => _errorMessage = 'PIN must be between 4 and 6 digits.');
        return;
      }
      if (_selectedLockType == LockType.password && secret.length < 6) {
        setState(() => _errorMessage = 'Password must be at least 6 characters.');
        return;
      }
      if (secret != confirm) {
        setState(() => _errorMessage = 'Confirmation does not match. Please re-check.');
        return;
      }

      secretToSave = secret;
    } else {
      if (_patternPrimary.length < 4) {
        setState(() => _errorMessage = 'Pattern must connect at least 4 dots.');
        return;
      }
      if (_patternConfirm.isEmpty) {
        setState(() => _errorMessage = 'Please draw the pattern again to confirm.');
        return;
      }
      if (_patternPrimary.join('-') != _patternConfirm.join('-')) {
        setState(() {
          _errorMessage = 'Patterns do not match. Please redraw to confirm.';
          _patternConfirm = [];
        });
        return;
      }

      secretToSave = _patternPrimary.join('-');
    }

    setState(() => _isSubmitting = true);

    try {
      // 1. Update credentials in secure storage without losing user profile or diary data
      final newCode = HashHelper.generateRecoveryCode();
      await _securityService.updateCredentialsAfterRecovery(
        newLockType: _selectedLockType,
        newSecret: secretToSave,
        newRecoveryCode: newCode,
      );

      // 2. Load existing profile or fallback
      final storage = await StorageService.init();
      var profile = _profile ?? storage.loadUserProfile();
      if (profile.name.isEmpty) {
        profile = profile.copyWith(name: 'Friend', isSetupComplete: true);
        await storage.saveUserProfile(profile);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Security lock reset successfully. Welcome back to Miora!'),
          behavior: SnackBarBehavior.floating,
        ),
      );

      // 3. Directly enter Miora Sanctuary Shell
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (context) => MainNavShell(userProfile: profile),
        ),
        (route) => false,
      );
    } catch (e) {
      setState(() {
        _errorMessage = 'Failed to reset lock. Please try again.';
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(_isVerified ? 'Create New Lock' : 'Account Recovery'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 540),
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: _isVerified
                  ? _buildSetNewLockView(theme, isDark)
                  : _buildVerifyIdentityView(theme, isDark),
            ),
          ),
        ),
      ),
    );
  }

  // =========================================================================
  // VIEW 1: VERIFY IDENTITY (HOBBIES OR CODE)
  // =========================================================================
  Widget _buildVerifyIdentityView(ThemeData theme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),

        // Header Icon
        Center(
          child: Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkPrimaryContainer
                  : AppColors.lightPrimaryContainer,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.shield_outlined,
              size: 38,
              color: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
            ),
          ),
        ),

        const SizedBox(height: 18),

        Text(
          'Forgot your Password or PIN?',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),

        const SizedBox(height: 8),

        Text(
          'Answer your security question below to verify your identity and regain access without losing your private data.',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: isDark
                ? AppColors.darkTextSecondary
                : AppColors.lightTextSecondary,
            height: 1.45,
          ),
        ),

        const SizedBox(height: 20),

        // Tab Selector: Hobbies (Default) vs Recovery Code
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkCard : AppColors.lightCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
            ),
          ),
          padding: const EdgeInsets.all(4),
          child: Row(
            children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() {
                    _recoveryMethodTab = 0;
                    _errorMessage = null;
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _recoveryMethodTab == 0
                          ? (isDark ? AppColors.darkSurface : AppColors.lightSurface)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '🎨 My Hobbies',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: _recoveryMethodTab == 0 ? FontWeight.bold : FontWeight.w500,
                        color: _recoveryMethodTab == 0
                            ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                            : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() {
                    _recoveryMethodTab = 1;
                    _errorMessage = null;
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: _recoveryMethodTab == 1
                          ? (isDark ? AppColors.darkSurface : AppColors.lightSurface)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '🔑 Recovery Code',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: _recoveryMethodTab == 1 ? FontWeight.bold : FontWeight.w500,
                        color: _recoveryMethodTab == 1
                            ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                            : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // METHOD 1: HOBBIES VERIFICATION
        if (_recoveryMethodTab == 0) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.lightCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Security Question:',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isDark ? AppColors.darkTextTertiary : AppColors.lightTextTertiary,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'What are the joyful interests & hobbies you selected for your sanctuary?',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8.0,
                  runSpacing: 10.0,
                  children: _availableHobbies.map((hobby) {
                    final isSelected = _selectedHobbies.contains(hobby);
                    return FilterChip(
                      label: Text(hobby),
                      selected: isSelected,
                      onSelected: (_) => _toggleHobby(hobby),
                      selectedColor: isDark
                          ? AppColors.darkPrimaryContainer
                          : AppColors.lightPrimaryContainer,
                      checkmarkColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                      backgroundColor: isDark ? AppColors.darkSurface : AppColors.lightSurface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: isSelected
                              ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                              : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                          width: 1.5,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ] else ...[
          // METHOD 2: 12-CHAR CODE
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark ? AppColors.darkCard : AppColors.lightCard,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Enter 12-Character Recovery Key',
                  style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _recoveryInputController,
                  textCapitalization: TextCapitalization.characters,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 2.0,
                    fontFamily: 'monospace',
                  ),
                  textAlign: TextAlign.center,
                  decoration: const InputDecoration(
                    hintText: 'MIOR-XXXX-XXXX',
                  ),
                  onSubmitted: (_) => _verifyByCode(),
                ),
              ],
            ),
          ),
        ],

        const SizedBox(height: 16),

        // Error message banner
        if (_errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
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
          const SizedBox(height: 16),
        ],

        // Submit button
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 50),
          ),
          onPressed: _isSubmitting
              ? null
              : () {
                  if (_recoveryMethodTab == 0) {
                    _verifyByHobbies();
                  } else {
                    _verifyByCode();
                  }
                },
          child: _isSubmitting
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(_recoveryMethodTab == 0 ? 'Verify My Identity' : 'Verify Recovery Key'),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward_rounded, size: 18),
                  ],
                ),
        ),

        const SizedBox(height: 20),
      ],
    );
  }

  // =========================================================================
  // VIEW 2: SET NEW LOCK
  // =========================================================================
  Widget _buildSetNewLockView(ThemeData theme, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Success Badge
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.4)),
          ),
          child: const Row(
            children: [
              Icon(Icons.check_circle_rounded, color: AppColors.success, size: 22),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Identity Verified! Create your new PIN, Password, or Pattern below.',
                  style: TextStyle(
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),

        // Lock Type Selector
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
                  onTap: () {
                    setState(() {
                      _selectedLockType = type;
                      _newSecretController.clear();
                      _confirmSecretController.clear();
                      _patternPrimary = [];
                      _patternConfirm = [];
                      _isPatternConfirming = false;
                      _errorMessage = null;
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? (isDark ? AppColors.darkSurface : AppColors.lightSurface)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      type == LockType.pin
                          ? 'PIN'
                          : type == LockType.password
                              ? 'Password'
                              : 'Pattern',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                        color: isSelected
                            ? (isDark ? AppColors.darkTextPrimary : AppColors.lightTextPrimary)
                            : (isDark ? AppColors.darkTextSecondary : AppColors.lightTextSecondary),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        const SizedBox(height: 20),

        // Lock Inputs
        if (_selectedLockType == LockType.pin) ...[
          TextField(
            controller: _newSecretController,
            keyboardType: TextInputType.number,
            obscureText: _obscureNew,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Enter New 4-6 Digit PIN',
              prefixIcon: const Icon(Icons.pin_rounded),
              suffixIcon: IconButton(
                icon: Icon(_obscureNew ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscureNew = !_obscureNew),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _confirmSecretController,
            keyboardType: TextInputType.number,
            obscureText: _obscureConfirm,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: InputDecoration(
              labelText: 'Confirm New PIN',
              prefixIcon: const Icon(Icons.check_circle_outline_rounded),
              suffixIcon: IconButton(
                icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
          ),
        ] else if (_selectedLockType == LockType.password) ...[
          TextField(
            controller: _newSecretController,
            obscureText: _obscureNew,
            decoration: InputDecoration(
              labelText: 'Enter New Password',
              prefixIcon: const Icon(Icons.lock_outline_rounded),
              suffixIcon: IconButton(
                icon: Icon(_obscureNew ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscureNew = !_obscureNew),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _confirmSecretController,
            obscureText: _obscureConfirm,
            decoration: InputDecoration(
              labelText: 'Confirm New Password',
              prefixIcon: const Icon(Icons.check_circle_outline_rounded),
              suffixIcon: IconButton(
                icon: Icon(_obscureConfirm ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                onPressed: () => setState(() => _obscureConfirm = !_obscureConfirm),
              ),
            ),
          ),
        ] else ...[
          _buildPatternGrid(theme, isDark),
        ],

        const SizedBox(height: 16),

        if (_errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline_rounded, color: AppColors.error, size: 20),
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
          const SizedBox(height: 16),
        ],

        ElevatedButton(
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 50),
          ),
          onPressed: _isSubmitting ? null : _submitNewLock,
          child: _isSubmitting
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text('Save & Unlock Miora'),
                    SizedBox(width: 8),
                    Icon(Icons.lock_open_rounded, size: 18),
                  ],
                ),
        ),

        const SizedBox(height: 24),
      ],
    );
  }

  // =========================================================================
  // PATTERN GRID HELPER
  // =========================================================================
  Widget _buildPatternGrid(ThemeData theme, bool isDark) {
    final activeList = _isPatternConfirming ? _patternConfirm : _patternPrimary;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : AppColors.lightCard,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightBorder,
        ),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _isPatternConfirming
                    ? 'Confirm Pattern (${activeList.length} dots)'
                    : 'Draw Pattern (${activeList.length} dots)',
                style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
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
                child: const Text('Clear'),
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
              final isTapped = activeList.contains(dotNumber);
              final order = activeList.indexOf(dotNumber) + 1;

              return InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  if (!activeList.contains(dotNumber)) {
                    setState(() {
                      activeList.add(dotNumber);
                    });
                  }
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: isTapped
                        ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                        : (isDark ? AppColors.darkSurface : AppColors.lightSurface),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isTapped
                          ? (isDark ? AppColors.darkPrimary : AppColors.lightPrimary)
                          : (isDark ? AppColors.darkBorder : AppColors.lightBorder),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: isTapped
                        ? Text(
                            '$order',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                            ),
                          )
                        : Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: isDark ? AppColors.darkTextTertiary : AppColors.lightTextTertiary,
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

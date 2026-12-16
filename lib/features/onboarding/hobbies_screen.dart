import 'package:flutter/material.dart';
import '../../core/constants/app_constants.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/miora_button.dart';
import '../../core/widgets/miora_card.dart';
import 'profile_screen.dart';

/// HobbiesScreen allows the user to select joyful interests or add custom ones.
class HobbiesScreen extends StatefulWidget {
  final String userName;

  const HobbiesScreen({
    super.key,
    required this.userName,
  });

  @override
  State<HobbiesScreen> createState() => _HobbiesScreenState();
}

class _HobbiesScreenState extends State<HobbiesScreen> {
  late List<String> _availableHobbies;
  final Set<String> _selectedHobbies = {};
  final TextEditingController _customHobbyController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _availableHobbies = List.from(AppConstants.defaultHobbies);
  }

  @override
  void dispose() {
    _customHobbyController.dispose();
    super.dispose();
  }

  void _toggleHobby(String hobby) {
    setState(() {
      if (_selectedHobbies.contains(hobby)) {
        _selectedHobbies.remove(hobby);
      } else {
        _selectedHobbies.add(hobby);
      }
    });
  }

  void _showAddCustomHobbyDialog() {
    _customHobbyController.clear();
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Add Custom Interest'),
          content: TextField(
            controller: _customHobbyController,
            autofocus: true,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText: 'e.g. Photography, Yoga, Stargazing',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(90, 44),
              ),
              onPressed: () {
                final text = _customHobbyController.text.trim();
                if (text.isNotEmpty) {
                  setState(() {
                    if (!_availableHobbies.contains(text)) {
                      _availableHobbies.add(text);
                    }
                    _selectedHobbies.add(text);
                  });
                  Navigator.of(dialogContext).pop();
                }
              },
              child: const Text('Add'),
            ),
          ],
        );
      },
    );
  }

  void _onContinue() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ProfileScreen(
          userName: widget.userName,
          selectedHobbies: _selectedHobbies.toList(),
        ),
      ),
    );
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
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Step indicator
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.darkPrimaryContainer
                              : AppColors.lightPrimaryContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Step 2 of 4',
                          style: TextStyle(
                            color: isDark
                                ? AppColors.darkPrimary
                                : AppColors.lightPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Title
                  Text(
                    'What brings you joy, ${widget.userName}?',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),

                  const SizedBox(height: 8),

                  // Subtitle
                  Text(
                    'Select topics you enjoy. Miora uses these to suggest uplifting conversations when you feel low or overwhelmed.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: isDark
                          ? AppColors.darkTextSecondary
                          : AppColors.lightTextSecondary,
                      height: 1.5,
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Chips Container Card
                  Expanded(
                    child: MioraCard(
                      padding: const EdgeInsets.all(18),
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: Wrap(
                          spacing: 10.0,
                          runSpacing: 12.0,
                          children: [
                            ..._availableHobbies.map((hobby) {
                              final isSelected = _selectedHobbies.contains(hobby);
                              return FilterChip(
                                label: Text(hobby),
                                selected: isSelected,
                                onSelected: (_) => _toggleHobby(hobby),
                                selectedColor: isDark
                                    ? AppColors.darkPrimaryContainer
                                    : AppColors.lightPrimaryContainer,
                                checkmarkColor: isDark
                                    ? AppColors.darkPrimary
                                    : AppColors.lightPrimary,
                                labelStyle: TextStyle(
                                  color: isSelected
                                      ? (isDark
                                          ? AppColors.darkOnPrimaryContainer
                                          : AppColors.lightOnPrimaryContainer)
                                      : (isDark
                                          ? AppColors.darkTextPrimary
                                          : AppColors.lightTextPrimary),
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                                backgroundColor: isDark
                                    ? AppColors.darkCardElevated
                                    : AppColors.lightCard,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                  side: BorderSide(
                                    color: isSelected
                                        ? (isDark
                                            ? AppColors.darkPrimary
                                            : AppColors.lightPrimary)
                                        : Colors.transparent,
                                    width: 1.8,
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                              );
                            }),

                            // Add custom hobby ActionChip
                            ActionChip(
                              avatar: Icon(
                                Icons.add_rounded,
                                size: 18,
                                color: isDark
                                    ? AppColors.darkSecondary
                                    : AppColors.lightSecondary,
                              ),
                              label: Text(
                                'Add your own',
                                style: TextStyle(
                                  color: isDark
                                      ? AppColors.darkSecondary
                                      : AppColors.lightSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              onPressed: _showAddCustomHobbyDialog,
                              backgroundColor: isDark
                                  ? AppColors.darkSurface
                                  : AppColors.lightSurface,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                                side: BorderSide(
                                  color: isDark
                                      ? AppColors.darkSecondary.withValues(alpha: 0.4)
                                      : AppColors.lightSecondary.withValues(alpha: 0.4),
                                ),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Continue button
                  MioraButton(
                    label: _selectedHobbies.isEmpty
                        ? 'Select at least one hobby'
                        : 'Continue (${_selectedHobbies.length} selected)',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: _selectedHobbies.isNotEmpty ? _onContinue : null,
                  ),

                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

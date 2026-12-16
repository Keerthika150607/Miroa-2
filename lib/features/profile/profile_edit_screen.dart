import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/miora_button.dart';
import '../../core/widgets/miora_card.dart';
import '../../core/widgets/profile_avatar.dart';
import '../../core/widgets/sanctuary_background.dart';
import '../../models/user_profile.dart';
import '../../services/storage_service.dart';

/// ProfileEditScreen lets users update their display name, bio, avatar preset, and joy/hobbies list.
class ProfileEditScreen extends StatefulWidget {
  final UserProfile userProfile;

  const ProfileEditScreen({
    super.key,
    required this.userProfile,
  });

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late final TextEditingController _nameController;
  late final TextEditingController _bioController;
  final TextEditingController _customHobbyController = TextEditingController();

  late String _selectedAvatarPreset;
  late final Set<String> _selectedHobbies;
  bool _isSaving = false;

  final List<String> _extendedAvatarPresets = [
    '🌿 Nature',
    '☕ Calm',
    '🎨 Creative',
    '🎧 Music',
    '✨ Sparkle',
    '🌙 Night',
    '🌸 Blossom',
    '🌊 Ocean',
    '🐱 Cat',
    '🦊 Fox',
    '🌻 Sun',
    '🍵 Matcha',
  ];

  final List<String> _availableHobbies = [
    'Reading',
    'Music',
    'Gaming',
    'Travel',
    'Cooking',
    'Movies',
    'Cricket',
    'Art & Sketching',
    'Nature Walks',
    'Writing',
    'Meditation',
    'Photography',
  ];

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.userProfile.name);
    _bioController = TextEditingController(text: widget.userProfile.bio);
    _selectedAvatarPreset = widget.userProfile.avatarPreset;
    _selectedHobbies = widget.userProfile.hobbies.toSet();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _bioController.dispose();
    _customHobbyController.dispose();
    super.dispose();
  }

  void _addCustomHobby(String hobby) {
    final clean = hobby.trim();
    if (clean.isNotEmpty && !_selectedHobbies.contains(clean)) {
      setState(() {
        _selectedHobbies.add(clean);
        _customHobbyController.clear();
      });
    }
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your name.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final storage = await StorageService.init();
    final updated = widget.userProfile.copyWith(
      name: name,
      bio: _bioController.text.trim(),
      avatarPreset: _selectedAvatarPreset,
      hobbies: _selectedHobbies.toList(),
    );

    await storage.saveUserProfile(updated);

    if (mounted) {
      setState(() => _isSaving = false);
      Navigator.of(context).pop(updated);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return SanctuaryBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          title: const Text('Edit Profile'),
          actions: [
            TextButton(
              onPressed: _isSaving ? null : _saveProfile,
              child: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save', style: TextStyle(fontWeight: FontWeight.w700)),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Avatar Preset Selector
                  Center(
                    child: Column(
                      children: [
                        ProfileAvatar(
                          avatarPreset: _selectedAvatarPreset,
                          size: 84,
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Choose Avatar Preset:',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: _extendedAvatarPresets.map((preset) {
                            final isSelected = _selectedAvatarPreset == preset;
                            return ChoiceChip(
                              label: Text(preset, style: const TextStyle(fontSize: 13)),
                              selected: isSelected,
                              selectedColor: isDark
                                  ? AppColors.darkPrimaryContainer
                                  : AppColors.lightPrimaryContainer,
                              onSelected: (val) {
                                if (val) {
                                  setState(() => _selectedAvatarPreset = preset);
                                }
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // 2. Name & Bio Inputs
                  MioraCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Personal Details',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Your Name or Preferred Nickname',
                            prefixIcon: Icon(Icons.person_outline_rounded),
                          ),
                        ),
                        const SizedBox(height: 14),
                        TextField(
                          controller: _bioController,
                          maxLines: 2,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: const InputDecoration(
                            labelText: 'Personal Sanctuary Bio / Gentle Note',
                            hintText: 'e.g. Taking things one peaceful step at a time',
                            prefixIcon: Icon(Icons.edit_note_rounded),
                            alignLabelWithHint: true,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // 3. Hobbies & Joy Topics
                  MioraCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Joy & Hobbies',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Miora uses these topics for uplifting distractions and comforting chats.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: isDark
                                ? AppColors.darkTextSecondary
                                : AppColors.lightTextSecondary,
                          ),
                        ),
                        const SizedBox(height: 14),

                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: _availableHobbies.map((hobby) {
                            final isSelected = _selectedHobbies.contains(hobby);
                            return FilterChip(
                              label: Text(hobby),
                              selected: isSelected,
                              onSelected: (val) {
                                setState(() {
                                  if (val) {
                                    _selectedHobbies.add(hobby);
                                  } else {
                                    _selectedHobbies.remove(hobby);
                                  }
                                });
                              },
                            );
                          }).toList(),
                        ),

                        const SizedBox(height: 14),

                        // Custom hobby input
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _customHobbyController,
                                decoration: const InputDecoration(
                                  hintText: 'Add custom hobby...',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                ),
                                onSubmitted: _addCustomHobby,
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              onPressed: () =>
                                  _addCustomHobby(_customHobbyController.text),
                              icon: const Icon(Icons.add_rounded),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  MioraButton(
                    label: 'Save Profile',
                    icon: Icons.check_rounded,
                    onPressed: _isSaving ? null : _saveProfile,
                  ),

                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}

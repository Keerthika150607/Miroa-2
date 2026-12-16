import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/miora_button.dart';
import '../../core/widgets/miora_card.dart';
import '../../core/widgets/sanctuary_background.dart';
import '../../models/trusted_person.dart';
import '../../services/trusted_people_service.dart';

/// TrustedPeopleScreen provides full CRUD management of the user's emotional support circle
/// along with 24/7 crisis resource guidance.
class TrustedPeopleScreen extends StatefulWidget {
  const TrustedPeopleScreen({super.key});

  @override
  State<TrustedPeopleScreen> createState() => _TrustedPeopleScreenState();
}

class _TrustedPeopleScreenState extends State<TrustedPeopleScreen> {
  TrustedPeopleService? _service;
  List<TrustedPerson> _contacts = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  Future<void> _loadContacts() async {
    setState(() => _isLoading = true);
    final service = await TrustedPeopleService.init();
    final list = await service.getTrustedPeople();

    if (mounted) {
      setState(() {
        _service = service;
        _contacts = list;
        _isLoading = false;
      });
    }
  }

  void _showAddEditDialog({TrustedPerson? existing}) {
    final nameController = TextEditingController(text: existing?.name ?? '');
    final phoneController = TextEditingController(text: existing?.phoneNumber ?? '');
    final notesController = TextEditingController(text: existing?.notes ?? '');
    String relationship = existing?.relationship ?? 'Friend';

    const relationshipOptions = ['Friend', 'Family', 'Partner', 'Therapist', 'Mentor', 'Other'];

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            final theme = Theme.of(dialogContext);
            final isDark = theme.brightness == Brightness.dark;

            return AlertDialog(
              title: Text(existing == null ? 'Add Trusted Person' : 'Edit Contact'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: nameController,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                        labelText: 'Name',
                        hintText: 'e.g. Sarah Jenkins',
                        prefixIcon: Icon(Icons.person_outline_rounded),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Relationship Dropdown
                    InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Relationship',
                        prefixIcon: Icon(Icons.favorite_outline_rounded),
                        contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      ),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: relationship,
                          isExpanded: true,
                          items: relationshipOptions.map((rel) {
                            return DropdownMenuItem(
                              value: rel,
                              child: Text(rel),
                            );
                          }).toList(),
                          onChanged: (val) {
                            if (val != null) {
                              setDialogState(() => relationship = val);
                            }
                          },
                        ),
                      ),
                    ),

                    const SizedBox(height: 14),

                    TextField(
                      controller: phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        hintText: 'e.g. +1 (555) 234-5678',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                    ),

                    const SizedBox(height: 14),

                    TextField(
                      controller: notesController,
                      maxLines: 2,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        labelText: 'Gentle Note (Optional)',
                        hintText: 'e.g. Always good for a peaceful walk or listening ear',
                        alignLabelWithHint: true,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isDark ? AppColors.darkPrimary : AppColors.lightPrimary,
                    foregroundColor: isDark ? const Color(0xFF0D241C) : Colors.white,
                    minimumSize: const Size(90, 42),
                  ),
                  onPressed: () async {
                    final name = nameController.text.trim();
                    final phone = phoneController.text.trim();
                    if (name.isEmpty) return;

                    final person = TrustedPerson(
                      id: existing?.id ?? DateTime.now().millisecondsSinceEpoch.toString(),
                      name: name,
                      relationship: relationship,
                      phoneNumber: phone,
                      notes: notesController.text.trim(),
                      createdAt: existing?.createdAt ?? DateTime.now(),
                    );

                    if (existing == null) {
                      await _service?.addTrustedPerson(person);
                    } else {
                      await _service?.updateTrustedPerson(person);
                    }

                    if (ctx.mounted) {
                      Navigator.of(ctx).pop();
                    }
                    if (mounted) {
                      _loadContacts();
                    }
                  },
                  child: Text(existing == null ? 'Add Contact' : 'Save Changes'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _deleteContact(TrustedPerson person) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Contact?'),
        content: Text('Remove ${person.name} from your trusted support circle?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              minimumSize: const Size(90, 42),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (shouldDelete == true && _service != null) {
      await _service!.deleteTrustedPerson(person.id);
      await _loadContacts();
    }
  }

  void _reachOut(TrustedPerson person) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Reach out to ${person.name}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                Text(
                  'Connecting with someone you trust is a brave and comforting step.',
                  style: TextStyle(color: Theme.of(ctx).colorScheme.onSurfaceVariant),
                ),
                const SizedBox(height: 20),
                ListTile(
                  leading: const Icon(Icons.phone_rounded, color: AppColors.success),
                  title: const Text('Call Contact'),
                  subtitle: Text(person.phoneNumber.isNotEmpty ? person.phoneNumber : 'No phone number set'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Calling ${person.name} (${person.phoneNumber})...'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.message_rounded, color: AppColors.moodOkay),
                  title: const Text('Send Message'),
                  subtitle: const Text('Send a gentle note or check-in message'),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Opening messaging for ${person.name}...'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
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
          title: const Text('Trusted People'),
          actions: [
            IconButton(
              tooltip: 'Add Person',
              icon: const Icon(Icons.person_add_rounded),
              onPressed: () => _showAddEditDialog(),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Explanatory Banner Card
                        MioraCard(
                          backgroundColor: isDark
                              ? AppColors.darkSecondaryContainer.withValues(alpha: 0.4)
                              : AppColors.lightSecondaryContainer.withValues(alpha: 0.6),
                          borderColor: isDark
                              ? AppColors.darkSecondary.withValues(alpha: 0.3)
                              : AppColors.lightSecondary.withValues(alpha: 0.3),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.favorite_rounded,
                                    size: 24,
                                    color: isDark
                                        ? AppColors.darkSecondary
                                        : AppColors.lightSecondary,
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    'Your Support Circle',
                                    style: theme.textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'People you trust can be part of your support circle. When you feel overwhelmed, Miora can gently remind you to reach out.',
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                  height: 1.45,
                                ),
                              ),
                              const SizedBox(height: 16),
                              MioraButton(
                                label: 'Add Trusted Person',
                                icon: Icons.person_add_rounded,
                                variant: MioraButtonVariant.secondary,
                                onPressed: () => _showAddEditDialog(),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),

                        Text(
                          'Support Circle (${_contacts.length})',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        const SizedBox(height: 14),

                        if (_contacts.isEmpty) ...[
                          MioraCard(
                            padding: const EdgeInsets.all(28),
                            child: Column(
                              children: [
                                Icon(
                                  Icons.people_outline_rounded,
                                  size: 44,
                                  color: isDark
                                      ? AppColors.darkTextTertiary
                                      : AppColors.lightTextTertiary,
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'No trusted people added yet',
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Add friends, family, or counselors you feel safe talking to.',
                                  textAlign: TextAlign.center,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: isDark
                                        ? AppColors.darkTextSecondary
                                        : AppColors.lightTextSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ] else ...[
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: _contacts.length,
                            separatorBuilder: (_, _) => const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final person = _contacts[index];
                              return _buildContactCard(context, person);
                            },
                          ),
                        ],

                        const SizedBox(height: 28),

                        // ==========================================
                        // SAFETY / IMMEDIATE CRISIS ASSISTANCE CARD
                        // ==========================================
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.darkSurface
                                : AppColors.lightCard,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                              color: AppColors.warning.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Row(
                                children: [
                                  Icon(
                                    Icons.health_and_safety_outlined,
                                    color: AppColors.warning,
                                    size: 24,
                                  ),
                                  SizedBox(width: 10),
                                  Text(
                                    'Immediate Support & Safety',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'If you feel unsafe, in deep distress, or need immediate human help, please consider reaching out to a trusted person or connecting with 24/7 confidential crisis services.',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  height: 1.45,
                                  color: isDark
                                      ? AppColors.darkTextSecondary
                                      : AppColors.lightTextSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isDark ? AppColors.darkCard : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Row(
                                  children: [
                                    Icon(Icons.phone_in_talk_rounded, color: AppColors.success, size: 20),
                                    SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Crisis & Suicide Lifeline: Call or text 988 (US/CA) or 112 (EU/Global)',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContactCard(BuildContext context, TrustedPerson person) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return MioraCard(
      onTap: () => _reachOut(person),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSecondaryContainer
                  : AppColors.lightSecondaryContainer,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                person.initials,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: isDark ? AppColors.darkSecondary : AppColors.lightSecondary,
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        person.name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.darkCardElevated
                            : AppColors.lightCard,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        person.relationship,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? AppColors.darkTextSecondary
                              : AppColors.lightTextSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  person.phoneNumber.isNotEmpty ? person.phoneNumber : 'Tap to reach out',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: isDark
                        ? AppColors.darkTextTertiary
                        : AppColors.lightTextTertiary,
                  ),
                ),
              ],
            ),
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert_rounded),
            color: isDark ? AppColors.darkSurface : Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            onSelected: (action) {
              if (action == 'edit') {
                _showAddEditDialog(existing: person);
              } else if (action == 'delete') {
                _deleteContact(person);
              }
            },
            itemBuilder: (ctx) => [
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined, size: 18),
                    SizedBox(width: 8),
                    Text('Edit Contact'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete_outline_rounded, color: AppColors.error, size: 18),
                    SizedBox(width: 8),
                    Text('Remove', style: TextStyle(color: AppColors.error)),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

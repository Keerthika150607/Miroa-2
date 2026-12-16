import 'dart:convert';

/// TrustedPerson represents a contact in the user's emotional support circle.
class TrustedPerson {
  final String id;
  final String name;
  final String relationship; // e.g. 'Friend', 'Family', 'Partner', 'Therapist', 'Mentor', 'Other'
  final String phoneNumber;
  final String notes;
  final DateTime createdAt;

  TrustedPerson({
    required this.id,
    required this.name,
    required this.relationship,
    required this.phoneNumber,
    this.notes = '',
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Get initials for avatar display
  String get initials {
    if (name.trim().isEmpty) return '?';
    final parts = name.trim().split(' ');
    if (parts.length > 1 && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts[0][0].toUpperCase();
  }

  /// Copies this model with updated fields
  TrustedPerson copyWith({
    String? id,
    String? name,
    String? relationship,
    String? phoneNumber,
    String? notes,
    DateTime? createdAt,
  }) {
    return TrustedPerson(
      id: id ?? this.id,
      name: name ?? this.name,
      relationship: relationship ?? this.relationship,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Converts model to Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'relationship': relationship,
      'phoneNumber': phoneNumber,
      'notes': notes,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  /// Creates model from Map
  factory TrustedPerson.fromMap(Map<String, dynamic> map) {
    return TrustedPerson(
      id: map['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: map['name'] as String? ?? '',
      relationship: map['relationship'] as String? ?? 'Friend',
      phoneNumber: map['phoneNumber'] as String? ?? '',
      notes: map['notes'] as String? ?? '',
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  /// JSON serialization
  String toJson() => jsonEncode(toMap());

  /// JSON deserialization
  factory TrustedPerson.fromJson(String source) {
    try {
      final map = jsonDecode(source) as Map<String, dynamic>;
      return TrustedPerson.fromMap(map);
    } catch (_) {
      return TrustedPerson(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        name: '',
        relationship: 'Friend',
        phoneNumber: '',
        createdAt: DateTime.now(),
      );
    }
  }
}

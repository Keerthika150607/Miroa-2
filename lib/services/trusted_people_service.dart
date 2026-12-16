import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/trusted_person.dart';

/// TrustedPeopleService manages the local CRUD operations for the user's support circle contacts.
class TrustedPeopleService {
  static const String _keyTrustedPeople = 'miora_trusted_people';

  final SharedPreferences _prefs;

  TrustedPeopleService(this._prefs);

  /// Initializes SharedPreferences instance
  static Future<TrustedPeopleService> init() async {
    final prefs = await SharedPreferences.getInstance();
    return TrustedPeopleService(prefs);
  }

  /// Returns all trusted people contacts from local storage
  Future<List<TrustedPerson>> getTrustedPeople() async {
    final rawJson = _prefs.getString(_keyTrustedPeople);
    if (rawJson == null || rawJson.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> list = jsonDecode(rawJson) as List<dynamic>;
      final people = list
          .map((item) => TrustedPerson.fromMap(item as Map<String, dynamic>))
          .toList();
      people.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return people;
    } catch (_) {
      return [];
    }
  }

  /// Adds a new contact to the support circle
  Future<void> addTrustedPerson(TrustedPerson person) async {
    final people = await getTrustedPeople();
    people.insert(0, person);
    await _saveList(people);
  }

  /// Updates an existing contact by ID
  Future<void> updateTrustedPerson(TrustedPerson person) async {
    final people = await getTrustedPeople();
    final index = people.indexWhere((p) => p.id == person.id);
    if (index >= 0) {
      people[index] = person;
      await _saveList(people);
    }
  }

  /// Deletes a contact from the support circle
  Future<void> deleteTrustedPerson(String id) async {
    final people = await getTrustedPeople();
    people.removeWhere((p) => p.id == id);
    await _saveList(people);
  }

  /// Clears all contacts (for reset / wipe data)
  Future<void> clearAllTrustedPeople() async {
    await _prefs.remove(_keyTrustedPeople);
  }

  Future<void> _saveList(List<TrustedPerson> people) async {
    final list = people.map((p) => p.toMap()).toList();
    await _prefs.setString(_keyTrustedPeople, jsonEncode(list));
  }
}

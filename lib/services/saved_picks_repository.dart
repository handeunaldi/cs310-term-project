import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/place.dart';

class SavedPicksRepository {
  SavedPicksRepository(String userId)
    : _key = 'places_to_go.saved_picks.$userId';

  final String _key;
  final _preferences = SharedPreferencesAsync();

  Future<List<Place>> load() async {
    final entries = await _preferences.getStringList(_key) ?? [];
    return [
      for (final entry in entries)
        Place.fromJson(jsonDecode(entry) as Map<String, dynamic>),
    ];
  }

  Future<void> save(List<Place> places) => _preferences.setStringList(_key, [
    for (final place in places) jsonEncode(place.toJson()),
  ]);
}

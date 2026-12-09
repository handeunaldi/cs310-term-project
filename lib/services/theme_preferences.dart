import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemePreferences {
  static const _key = 'places_to_go.theme_mode';
  final _preferences = SharedPreferencesAsync();

  Future<ThemeMode> load() async {
    try {
      final name = await _preferences.getString(_key);
      return ThemeMode.values.firstWhere(
        (mode) => mode.name == name,
        orElse: () => ThemeMode.system,
      );
    } catch (_) {
      return ThemeMode.system;
    }
  }

  Future<void> save(ThemeMode mode) => _preferences.setString(_key, mode.name);
}

import 'package:flutter/material.dart';

import '../services/theme_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeProvider(this._preferences, this._mode);

  final ThemePreferences _preferences;
  ThemeMode _mode;
  bool _isSaving = false;

  ThemeMode get mode => _mode;
  bool get isSaving => _isSaving;

  Future<void> setMode(ThemeMode mode) async {
    if (_isSaving || mode == _mode) return;

    _isSaving = true;
    notifyListeners();
    try {
      await _preferences.save(mode);
      _mode = mode;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }
}

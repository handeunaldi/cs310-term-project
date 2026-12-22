import 'package:flutter/foundation.dart';

import '../services/crew_icon_preferences.dart';

class CrewIconProvider extends ChangeNotifier {
  CrewIconProvider(this._preferences) {
    _load();
  }

  final CrewIconPreferences _preferences;
  Map<String, dynamic> _icons = {};
  bool _disposed = false;

  String? iconFor(String crewId) => _icons[crewId];

  Future<void> _load() async {
    try {
      _icons = await _preferences.load();
      if (!_disposed) notifyListeners();
    } catch (error) {
      debugPrint('Could not load the crew icons: $error');
    }
  }

  // Choosing the same icon again removes it
  Future<void> choose(String crewId, String icon) async {
    final icons = await _preferences.load();
    if (icons[crewId] == icon) {
      icons.remove(crewId);
    } else {
      icons[crewId] = icon;
    }
    await _preferences.save(icons);
    _icons = icons;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

// Keeps the crew icons one user chose on this device
class CrewIconPreferences {
  CrewIconPreferences(this.userId);

  final String userId;

  // The key is the crew id, the value is the icon name
  Future<Map<String, dynamic>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString('crew_icons_$userId');
    if (saved == null) return {};
    return jsonDecode(saved) as Map<String, dynamic>;
  }

  Future<void> save(Map<String, dynamic> icons) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('crew_icons_$userId', jsonEncode(icons));
  }
}

import 'package:shared_preferences/shared_preferences.dart';

// Remembers the last search of one user on this device
class LastSearchPreferences {
  LastSearchPreferences(this.userId);

  final String userId;

  Future<String?> load() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('last_search_$userId');
  }

  Future<void> save(String query) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('last_search_$userId', query);
  }
}

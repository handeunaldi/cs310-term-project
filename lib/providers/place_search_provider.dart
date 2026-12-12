import 'package:flutter/foundation.dart';

import '../models/place.dart';
import '../services/last_search_preferences.dart';
import '../services/place_search_service.dart';

class PlaceSearchProvider extends ChangeNotifier {
  PlaceSearchProvider(this._service, this._preferences) {
    _loadLastQuery();
  }

  final PlaceSearchService _service;
  final LastSearchPreferences _preferences;

  List<Place> _results = [];
  String _query = '';
  String? _lastQuery;
  bool _isLoading = false;
  String? _errorMessage;

  List<Place> get results => _results;
  String get query => _query;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  // The last search, also after the app was closed
  String? get lastQuery => _lastQuery;

  Future<void> search(String text) async {
    final query = text.trim();
    if (query.isEmpty) return;

    _query = query;
    _lastQuery = query;
    _results = [];
    _errorMessage = null;
    _isLoading = true;
    notifyListeners();
    _saveLastQuery(query);

    List<Place> places = [];
    String? message;
    try {
      places = await _service.search(query);
    } catch (error) {
      debugPrint('Place search failed: $error');
      message = 'Something went wrong. Please close and reopen the app.';
    }

    // Stop if the user searched for something else meanwhile
    if (query != _query) return;
    _results = places;
    _errorMessage = message;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadLastQuery() async {
    try {
      final saved = await _preferences.load();
      // A search made while loading is newer than the saved one
      if (_lastQuery != null) return;
      _lastQuery = saved;
      notifyListeners();
    } catch (error) {
      debugPrint('Could not load the last search: $error');
    }
  }

  Future<void> _saveLastQuery(String query) async {
    try {
      await _preferences.save(query);
    } catch (error) {
      debugPrint('Could not save the last search: $error');
    }
  }
}

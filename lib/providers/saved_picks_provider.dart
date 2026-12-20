import 'package:flutter/foundation.dart';

import '../models/place.dart';
import '../services/saved_picks_repository.dart';

class SavedPicksProvider extends ChangeNotifier {
  SavedPicksProvider(this._repository, {this.onPlacesChanged}) {
    reload();
  }

  final SavedPicksRepository _repository;
  // Used to copy the picks to the user's public profile
  final void Function(List<Place> places)? onPlacesChanged;

  List<Place> _places = const [];
  bool _isLoading = false;
  bool _isSaving = false;
  bool _loadFailed = false;
  bool _disposed = false;

  List<Place> get places => _places;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  bool get loadFailed => _loadFailed;

  Future<void> reload() async {
    if (_isLoading || _isSaving) return;
    _isLoading = true;
    _loadFailed = false;
    _notifyIfActive();

    try {
      _places = List.unmodifiable(await _repository.load());
      onPlacesChanged?.call(_places);
    } catch (_) {
      _loadFailed = true;
    } finally {
      _isLoading = false;
      _notifyIfActive();
    }
  }

  Future<void> addAll(Iterable<Place> places) {
    final byId = {
      for (final place in _places) place.id: place,
      for (final place in places) place.id: place,
    };
    return _save(byId.values.toList());
  }

  Future<void> remove(String placeId) =>
      _save(_places.where((place) => place.id != placeId).toList());

  Future<void> _save(List<Place> places) async {
    if (_isLoading || _isSaving || _loadFailed) {
      throw StateError('Saved places are unavailable.');
    }

    _isSaving = true;
    _notifyIfActive();
    try {
      await _repository.save(places);
      _places = List.unmodifiable(places);
      onPlacesChanged?.call(_places);
    } finally {
      _isSaving = false;
      _notifyIfActive();
    }
  }

  void _notifyIfActive() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

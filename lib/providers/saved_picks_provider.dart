import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/place.dart';
import '../services/saved_picks_repository.dart';

class SavedPicksProvider extends ChangeNotifier {
  SavedPicksProvider(this._repository, {this.updatePublicPicks}) {
    reload();
  }

  final SavedPicksRepository _repository;
  final Future<void> Function(List<Place> additions, String? removedId)?
  updatePublicPicks;
  Future<void> _profileUpdate = Future<void>.value();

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
    } catch (_) {
      _loadFailed = true;
    } finally {
      _isLoading = false;
      _notifyIfActive();
    }
  }

  Future<void> addAll(Iterable<Place> places) async {
    if (_loadFailed) await reload();
    final additions = places.toList();
    final byId = {
      for (final place in _places) place.id: place,
      for (final place in additions) place.id: place,
    };
    await _save(byId.values.toList(), additions: additions);
  }

  Future<void> remove(String placeId) async {
    await _save(
      _places.where((place) => place.id != placeId).toList(),
      removedId: placeId,
    );
  }

  void _updateProfile(List<Place> additions, String? removedId) {
    final update = updatePublicPicks;
    if (update == null) return;

    // Keep public changes in the order the user made them.
    _profileUpdate = _profileUpdate.then((_) async {
      if (_disposed) return;
      try {
        await update(additions, removedId);
      } catch (_) {
        debugPrint('Could not update the public saved places.');
      }
    });
  }

  Future<void> _save(
    List<Place> places, {
    List<Place> additions = const [],
    String? removedId,
  }) async {
    if (_isLoading || _isSaving || _loadFailed) {
      throw StateError('Saved places are unavailable.');
    }

    _isSaving = true;
    _notifyIfActive();
    try {
      await _repository.save(places);
      _places = List.unmodifiable(places);
      if (additions.isNotEmpty || removedId != null) {
        _updateProfile(additions, removedId);
      }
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

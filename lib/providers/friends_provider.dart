import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/public_profile.dart';
import '../services/friends_service.dart';

class FriendsProvider extends ChangeNotifier {
  FriendsProvider(this._service) {
    unawaited(_service.saveMyProfile().catchError((Object _) {}));
    reload();
  }

  final FriendsService _service;
  StreamSubscription<Set<String>>? _subscription;
  bool _disposed = false;

  Set<String> friendIds = const {};
  bool isLoading = true;
  bool loadFailed = false;
  bool isSaving = false;

  String get userId => _service.userId;
  bool isFriend(String profileId) => friendIds.contains(profileId);

  void reload() {
    unawaited(_subscription?.cancel());
    isLoading = true;
    loadFailed = false;
    notifyListeners();
    _subscription = _service.watchFriendIds().listen(
      (ids) {
        if (_disposed) return;
        friendIds = Set.unmodifiable(ids);
        isLoading = false;
        loadFailed = false;
        notifyListeners();
      },
      onError: (Object error) {
        if (_disposed) return;
        isLoading = false;
        loadFailed = true;
        notifyListeners();
      },
    );
  }

  Future<void> add(PublicProfile profile) =>
      _run(() => _service.addFriend(profile));

  Future<void> remove(PublicProfile profile) =>
      _run(() => _service.removeFriend(profile));

  Future<void> _run(Future<void> Function() work) async {
    if (isSaving) return;
    isSaving = true;
    notifyListeners();
    try {
      await work();
    } finally {
      isSaving = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}

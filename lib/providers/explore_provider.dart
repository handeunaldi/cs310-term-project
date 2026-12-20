import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/public_profile.dart';
import '../services/explore_service.dart';

class ExploreProvider extends ChangeNotifier {
  ExploreProvider(this._service, {this.userId}) {
    reload();
  }

  final ExploreService _service;
  final String? userId;
  StreamSubscription<List<PublicProfile>>? _subscription;
  bool _disposed = false;

  List<PublicProfile> profiles = const [];
  bool isLoading = true;
  bool loadFailed = false;

  void reload() {
    unawaited(_subscription?.cancel());
    isLoading = true;
    loadFailed = false;
    notifyListeners();
    _subscription = _service.watchProfiles().listen(
      (values) {
        if (_disposed) return;
        profiles = List.unmodifiable(
          values.where((profile) => profile.id != userId),
        );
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

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}

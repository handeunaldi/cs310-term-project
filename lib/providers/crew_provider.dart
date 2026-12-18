import 'dart:async';

import 'package:flutter/foundation.dart';

import '../models/crew.dart';
import '../models/place.dart';
import '../services/crew_service.dart';

enum JoinCrewResult { joined, alreadyMember, codeNotFound }

class CrewProvider extends ChangeNotifier {
  CrewProvider(this._service) {
    reload();
  }

  final CrewService _service;
  StreamSubscription<List<Crew>>? _subscription;
  bool _disposed = false;

  List<Crew> crews = const [];
  bool isLoading = true;
  bool loadFailed = false;
  String get userId => _service.userId;

  Crew? findCrew(String id) => crews.where((crew) => crew.id == id).firstOrNull;

  void reload() {
    unawaited(_subscription?.cancel());
    isLoading = true;
    loadFailed = false;
    notifyListeners();
    _subscription = _service.watchCrews().listen(
      (values) {
        if (_disposed) return;
        crews = List.unmodifiable(values);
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

  bool hasName(String name, {String? excluding}) => crews.any(
    (crew) =>
        crew.id != excluding &&
        crew.name.toLowerCase() == name.trim().toLowerCase(),
  );

  Future<Crew> create(String name, List<Place> spots, String? memberName) =>
      _service.create(name, spots, memberName);

  Future<JoinCrewResult> join(String code) async {
    if (crews.any((crew) => crew.inviteCode == code)) {
      return JoinCrewResult.alreadyMember;
    }
    return await _service.join(code)
        ? JoinCrewResult.joined
        : JoinCrewResult.codeNotFound;
  }

  Future<void> rename(Crew crew, String name) => _service.rename(crew, name);
  Future<void> delete(Crew crew) => _service.delete(crew);
  Future<void> share(Crew crew, List<Place> spots, String? memberName) =>
      _service.share(crew, spots, memberName);
  Future<void> removeAddition(Crew crew, String spotId, String? memberName) =>
      _service.removeAddition(crew, spotId, memberName);
  Future<void> saveVote(Crew crew, List<Place> places, String? memberName) =>
      _service.saveVote(crew, places, memberName);

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}

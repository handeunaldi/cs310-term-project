import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/crew.dart';
import '../models/place.dart';

class CrewService {
  CrewService(this._db, this.userId);

  final FirebaseFirestore _db;
  final String userId;
  final _random = Random.secure();
  static const _maxActivePlaces = 100;

  CollectionReference<Map<String, dynamic>> get _crews =>
      _db.collection('crews');
  CollectionReference<Map<String, dynamic>> get _invites =>
      _db.collection('crewInvites');

  Stream<List<Crew>> watchCrews() => _crews
      .where('memberIds', arrayContains: userId)
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.docs
                .map((doc) => Crew.fromJson(doc.id, doc.data()))
                .toList()
              ..sort(
                (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
              ),
      );

  Future<Crew> create(
    String name,
    List<Place> spots,
    String? memberName,
  ) async {
    final crewRef = _crews.doc();
    final places = {for (final place in spots) place.id: place};
    for (var attempt = 0; attempt < 12; attempt++) {
      final code = (10000 + _random.nextInt(90000)).toString();
      final inviteRef = _invites.doc(code);
      final crew = Crew(
        id: crewRef.id,
        name: name.trim(),
        ownerId: userId,
        memberIds: [userId],
        inviteCode: code,
        sharedPlaces: places,
        additions: {
          if (places.isNotEmpty) userId: _selection(memberName, places.keys),
        },
      );
      final created = await _db.runTransaction((transaction) async {
        if ((await transaction.get(inviteRef)).exists) return false;
        transaction.set(crewRef, crew.toJson());
        transaction.set(inviteRef, {'crewId': crew.id});
        return true;
      });
      if (created) return crew;
    }
    throw StateError('Could not reserve an invitation code.');
  }

  Future<bool> join(String code) => _db.runTransaction((transaction) async {
    final invite = await transaction.get(_invites.doc(code));
    final crewId = invite.data()?['crewId'];
    if (crewId is! String) return false;
    transaction.update(_crews.doc(crewId), {
      'memberIds': FieldValue.arrayUnion([userId]),
      'joinProof': '$code:$userId',
    });
    return true;
  });

  Future<void> rename(Crew crew, String name) =>
      _crews.doc(crew.id).update({'name': name.trim()});

  Future<void> delete(Crew crew) => _db.runTransaction((transaction) async {
    final ref = _crews.doc(crew.id);
    final doc = await transaction.get(ref);
    if (!doc.exists) return;
    final current = Crew.fromJson(doc.id, doc.data()!);
    transaction.delete(ref);
    transaction.delete(_invites.doc(current.inviteCode));
  });

  Future<void> share(Crew crew, List<Place> spots, String? memberName) =>
      _db.runTransaction((transaction) async {
        final ref = _crews.doc(crew.id);
        final doc = await transaction.get(ref);
        if (!doc.exists) throw StateError('This crew is unavailable.');
        final data = doc.data()!;
        final current = Crew.fromJson(doc.id, data);
        final incomingIds = spots.map((spot) => spot.id).toSet();
        if (current.activeSpotIds.union(incomingIds).length >
            _maxActivePlaces) {
          throw StateError('A crew can have up to $_maxActivePlaces places.');
        }
        final places = Map<String, dynamic>.of(
          data['sharedPlaces'] as Map<String, dynamic>,
        );
        for (final spot in spots) {
          places.putIfAbsent(spot.id, spot.toJson);
        }
        transaction.update(ref, {
          'sharedPlaces': places,
          ..._additionFields(current, memberName, {
            ...current.additionsFor(userId),
            ...incomingIds,
          }),
        });
      });

  Future<void> removeAddition(Crew crew, String id, String? memberName) =>
      _db.runTransaction((transaction) async {
        final ref = _crews.doc(crew.id);
        final doc = await transaction.get(ref);
        if (!doc.exists) throw StateError('This crew is unavailable.');
        final current = Crew.fromJson(doc.id, doc.data()!);
        final mine = current.additionsFor(userId);
        if (!mine.contains(id)) return;
        transaction.update(
          ref,
          _additionFields(
            current,
            memberName,
            mine.where((spotId) => spotId != id),
          ),
        );
      });

  Future<void> saveVote(Crew crew, List<Place> choices, String? memberName) =>
      _db.runTransaction((transaction) async {
        final ref = _crews.doc(crew.id);
        final doc = await transaction.get(ref);
        if (!doc.exists) throw StateError('This crew is unavailable.');
        final current = Crew.fromJson(doc.id, doc.data()!);
        final active = current.activeSpotIds;
        transaction.update(ref, {
          'votes.$userId': _selection(
            memberName,
            choices.map((place) => place.id).where(active.contains).toSet(),
          ).toJson(),
        });
      });

  Map<String, dynamic> _additionFields(
    Crew crew,
    String? memberName,
    Iterable<String> ids,
  ) => {
    // Old documents are converted when their additions are next edited.
    'spotIds': FieldValue.delete(),
    'legacySpotIds': crew.earlierPlaces.isEmpty
        ? FieldValue.delete()
        : crew.earlierPlaces,
    'additions.$userId': _selection(memberName, ids).toJson(),
  };

  CrewSelection _selection(String? displayName, Iterable<String> ids) {
    final name = displayName?.trim() ?? '';
    return CrewSelection(
      memberName: name.isEmpty
          ? 'Crew member'
          : String.fromCharCodes(name.runes.take(60)),
      spotIds: ids.toList(),
    );
  }
}

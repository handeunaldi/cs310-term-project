import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/crew.dart';
import '../models/place.dart';

class CrewService {
  CrewService(this._db, this.userId);

  final FirebaseFirestore _db;
  final String userId;
  final _random = Random.secure();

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

  Future<Crew> create(String name, List<Place> spots) async {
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
        spotIds: places.keys.toList(),
        sharedPlaces: places,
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
      _db.runTransaction((transaction) async {
        final ref = _crews.doc(crew.id);
        await transaction.get(ref);
        transaction.update(ref, {'name': name.trim()});
      });

  Future<void> delete(Crew crew) => _db.runTransaction((transaction) async {
    final ref = _crews.doc(crew.id);
    final doc = await transaction.get(ref);
    if (!doc.exists) return;
    final current = Crew.fromJson(doc.id, doc.data()!);
    transaction.delete(ref);
    transaction.delete(_invites.doc(current.inviteCode));
  });

  Future<void> share(Crew crew, List<Place> spots) => _db.runTransaction((
    transaction,
  ) async {
    final ref = _crews.doc(crew.id);
    final doc = await transaction.get(ref);
    if (!doc.exists) throw StateError('This crew is unavailable.');
    final current = Crew.fromJson(doc.id, doc.data()!);
    final places = Map<String, Place>.of(current.sharedPlaces);
    for (final spot in spots) {
      places.putIfAbsent(spot.id, () => spot);
    }
    transaction.update(ref, {
      'spotIds': places.keys.toList(),
      'sharedPlaces': places.map((id, place) => MapEntry(id, place.toJson())),
    });
  });
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/place.dart';
import '../models/public_profile.dart';

// Friend lists are kept in userFriends/{userId}.friendIds.
// Adding a real user writes both lists, so the friendship shows on both sides.
// Demo profiles have no account, so only the user's own list changes for them.
class FriendsService {
  FriendsService(
    this._db,
    this.userId, {
    required this.name,
    required this.username,
  });

  final FirebaseFirestore _db;
  final String userId;
  final String name;
  final String username;

  DocumentReference<Map<String, dynamic>> _friendsOf(String id) =>
      _db.collection('userFriends').doc(id);

  Stream<Set<String>> watchFriendIds() =>
      _friendsOf(userId).snapshots().map((doc) {
        final ids = doc.data()?['friendIds'];
        return {if (ids is List) ...ids.whereType<String>()};
      });

  DocumentReference<Map<String, dynamic>> get _publicProfile =>
      _db.collection('publicProfiles').doc(userId);

  // Creates or updates the user's profile so others can find them in Explore.
  Future<void> saveMyProfile() =>
      _publicProfile.set(_profileFields(), SetOptions(merge: true));

  Map<String, dynamic> _profileFields() {
    final initials = name
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word[0])
        .join()
        .toUpperCase();
    const colors = [0xFF984C40, 0xFF386557, 0xFF4A5A8C, 0xFF8C6A2F, 0xFF6B4A7A];
    return {
      'name': name,
      'username': username,
      'initials': initials.isEmpty ? '?' : initials,
      'avatarColor': colors[userId.hashCode.abs() % colors.length],
      'isUser': true,
    };
  }

  Future<void> updateSavedSpots(List<Place> additions, String? removedId) =>
      _db.runTransaction((transaction) async {
        final profile = _publicProfile;
        final document = await transaction.get(profile);
        final stored = document.data()?['savedSpots'];
        final places = <String, Map<String, dynamic>>{
          if (stored is List)
            for (final place in stored.whereType<Map<String, dynamic>>())
              Place.fromJson(place).id: place,
          for (final place in additions) place.id: place.toJson(),
        };
        places.remove(removedId);
        transaction.set(profile, {
          ..._profileFields(),
          'savedSpots': places.values.toList(),
        }, SetOptions(merge: true));
      });

  Future<void> addFriend(PublicProfile profile) {
    final batch = _db.batch();
    batch.set(_friendsOf(userId), {
      'friendIds': FieldValue.arrayUnion([profile.id]),
    }, SetOptions(merge: true));
    if (profile.isUser) {
      batch.set(_friendsOf(profile.id), {
        'friendIds': FieldValue.arrayUnion([userId]),
      }, SetOptions(merge: true));
    }
    return batch.commit();
  }

  Future<void> removeFriend(PublicProfile profile) {
    final batch = _db.batch();
    batch.set(_friendsOf(userId), {
      'friendIds': FieldValue.arrayRemove([profile.id]),
    }, SetOptions(merge: true));
    if (profile.isUser) {
      batch.set(_friendsOf(profile.id), {
        'friendIds': FieldValue.arrayRemove([userId]),
      }, SetOptions(merge: true));
    }
    return batch.commit();
  }
}

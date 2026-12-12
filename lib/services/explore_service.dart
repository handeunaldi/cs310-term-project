import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/public_profile.dart';

class ExploreService {
  ExploreService(this._db);

  final FirebaseFirestore _db;

  Stream<List<PublicProfile>> watchProfiles() => _db
      .collection('publicProfiles')
      .snapshots()
      .map(
        (snapshot) =>
            snapshot.docs
                .map((doc) => PublicProfile.fromJson(doc.id, doc.data()))
                .toList()
              ..sort(
                (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
              ),
      );
}

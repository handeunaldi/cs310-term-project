import 'place.dart';

class Crew {
  final String id;
  final String name;
  final String ownerId;
  final List<String> memberIds;
  final String inviteCode;
  final List<String> spotIds;
  final Map<String, Place> sharedPlaces;

  const Crew({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.memberIds,
    required this.inviteCode,
    required this.spotIds,
    required this.sharedPlaces,
  });

  factory Crew.fromJson(String id, Map<String, dynamic> json) {
    final places = json['sharedPlaces'];
    return Crew(
      id: id,
      name: json['name'] is String ? json['name'] as String : 'Unnamed crew',
      ownerId: json['ownerId'] is String ? json['ownerId'] as String : '',
      memberIds: _ids(json['memberIds']),
      inviteCode: json['inviteCode'] is String
          ? json['inviteCode'] as String
          : '',
      spotIds: _ids(json['spotIds']),
      sharedPlaces: Map.unmodifiable({
        if (places is Map)
          for (final entry in places.entries)
            if (entry.key is String && entry.value is Map<String, dynamic>)
              entry.key as String: Place.fromJson(
                entry.value as Map<String, dynamic>,
              ),
      }),
    );
  }

  static List<String> _ids(Object? value) => List.unmodifiable(
    value is List ? value.whereType<String>() : const <String>[],
  );

  Map<String, dynamic> toJson() => {
    'name': name,
    'ownerId': ownerId,
    'memberIds': memberIds,
    'inviteCode': inviteCode,
    'spotIds': spotIds,
    'sharedPlaces': sharedPlaces.map(
      (id, place) => MapEntry(id, place.toJson()),
    ),
  };

  String get letter =>
      name.isEmpty ? '?' : String.fromCharCode(name.runes.first).toUpperCase();

  String get summary =>
      '${memberIds.length} ${memberIds.length == 1 ? 'member' : 'members'} · '
      '${spotIds.length} ${spotIds.length == 1 ? 'spot' : 'spots'}';
}

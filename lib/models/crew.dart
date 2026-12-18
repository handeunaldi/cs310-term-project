import 'place.dart';

class Crew {
  final String id;
  final String name;
  final String ownerId;
  final List<String> memberIds;
  final String inviteCode;
  final Map<String, Place> sharedPlaces;
  final Map<String, CrewSelection> votes;
  final Map<String, CrewSelection> additions;
  final List<String> earlierPlaces;

  Crew({
    required this.id,
    required this.name,
    required this.ownerId,
    required this.memberIds,
    required this.inviteCode,
    required this.sharedPlaces,
    this.votes = const {},
    this.additions = const {},
    this.earlierPlaces = const [],
  });

  factory Crew.fromJson(String id, Map<String, dynamic> json) {
    final places = json['sharedPlaces'];
    final members = _ids(json['memberIds']);
    final hasAttribution =
        json.containsKey('additions') || json.containsKey('legacySpotIds');
    final oldPlaces = hasAttribution ? const <String>[] : _ids(json['spotIds']);
    final additions = oldPlaces.isNotEmpty && members.length == 1
        ? {members.first: CrewSelection(memberName: '', spotIds: oldPlaces)}
        : _selections(json['additions']);
    return Crew(
      id: id,
      name: json['name'] is String ? json['name'] as String : 'Unnamed crew',
      ownerId: json['ownerId'] is String ? json['ownerId'] as String : '',
      memberIds: members,
      inviteCode: json['inviteCode'] is String
          ? json['inviteCode'] as String
          : '',
      sharedPlaces: Map.unmodifiable({
        if (places is Map)
          for (final entry in places.entries)
            if (entry.key is String && entry.value is Map<String, dynamic>)
              entry.key as String: Place.fromJson(
                entry.value as Map<String, dynamic>,
              ),
      }),
      votes: _selections(json['votes']),
      additions: additions,
      earlierPlaces: hasAttribution
          ? _ids(json['legacySpotIds'])
          : members.length == 1
          ? const []
          : oldPlaces,
    );
  }

  static Map<String, CrewSelection> _selections(Object? value) {
    if (value is! Map) return const {};
    final selections = <String, CrewSelection>{};
    for (final entry in value.entries) {
      final id = entry.key;
      final data = entry.value;
      if (id is String && data is Map<String, dynamic>) {
        selections[id] = CrewSelection.fromJson(data);
      }
    }
    return Map.unmodifiable(selections);
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'ownerId': ownerId,
    'memberIds': memberIds,
    'inviteCode': inviteCode,
    'sharedPlaces': sharedPlaces.map(
      (id, place) => MapEntry(id, place.toJson()),
    ),
    if (votes.isNotEmpty)
      'votes': votes.map((id, vote) => MapEntry(id, vote.toJson())),
    'additions': additions.map((id, picks) => MapEntry(id, picks.toJson())),
    if (earlierPlaces.isNotEmpty) 'legacySpotIds': earlierPlaces,
  };

  List<String> additionsFor(String memberId) =>
      additions[memberId]?.spotIds ?? const [];

  late final Set<String> activeSpotIds = Set.unmodifiable({
    ...earlierPlaces.where(sharedPlaces.containsKey),
    for (final memberId in memberIds)
      ...additionsFor(memberId).where(sharedPlaces.containsKey),
  });

  Map<String, int> voteCounts() {
    final counts = {for (final id in activeSpotIds) id: 0};
    for (final memberId in memberIds.toSet()) {
      final selections = votes[memberId]?.spotIds.toSet() ?? const <String>{};
      for (final spotId in selections) {
        final count = counts[spotId];
        if (count != null) counts[spotId] = count + 1;
      }
    }
    return counts;
  }

  Place placeFor(String id) =>
      sharedPlaces[id] ??
      Place(id: id, name: id, area: '', rating: 0, review: '');

  String get letter =>
      name.isEmpty ? '?' : String.fromCharCode(name.runes.first).toUpperCase();

  String get summary {
    final count = activeSpotIds.length;
    return '${memberIds.length} ${memberIds.length == 1 ? 'member' : 'members'} · '
        '$count ${count == 1 ? 'spot' : 'spots'}';
  }
}

class CrewSelection {
  final String memberName;
  final List<String> spotIds;

  const CrewSelection({required this.memberName, required this.spotIds});

  factory CrewSelection.fromJson(Map<String, dynamic> json) {
    final name = json['memberName'];
    return CrewSelection(
      memberName: name is String ? name : '',
      spotIds: _ids(json['spotIds']),
    );
  }

  Map<String, dynamic> toJson() => {
    'memberName': memberName,
    'spotIds': spotIds,
  };
}

List<String> _ids(Object? value) => List.unmodifiable(
  value is List ? value.whereType<String>() : const <String>[],
);

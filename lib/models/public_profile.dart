import 'json_values.dart';
import 'place.dart';

class PublicProfile {
  final String id;
  final String name;
  final String username;
  final String initials;
  final int avatarColor;
  final List<Place> savedSpots;
  final int visited;
  // True for people with an account, false for demo profiles
  final bool isUser;

  const PublicProfile({
    required this.id,
    required this.name,
    required this.username,
    required this.initials,
    required this.avatarColor,
    required this.savedSpots,
    required this.visited,
    this.isUser = false,
  });

  factory PublicProfile.fromJson(String id, Map<String, dynamic> json) {
    final places = json['savedSpots'];
    final avatarColor = json['avatarColor'];
    final visited = json['visited'];
    return PublicProfile(
      id: id,
      name: jsonString(json['name'], 'Unknown profile'),
      username: jsonString(json['username']),
      initials: jsonString(json['initials'], '?'),
      avatarColor: avatarColor is num && avatarColor.isFinite
          ? avatarColor.toInt()
          : 0xFF386557,
      savedSpots: List.unmodifiable([
        if (places is List)
          for (final place in places.whereType<Map<String, dynamic>>())
            Place.fromJson(place),
      ]),
      visited: visited is num && visited.isFinite ? visited.toInt() : 0,
      isUser: json['isUser'] == true,
    );
  }

  String get firstName => name.split(RegExp(r"\s+")).first;

  Map<String, dynamic> toJson() => {
    'name': name,
    'username': username,
    'initials': initials,
    'avatarColor': avatarColor,
    'savedSpots': savedSpots.map((place) => place.toJson()).toList(),
    'visited': visited,
    'isUser': isUser,
  };
}

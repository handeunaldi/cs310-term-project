import 'json_values.dart';

// Used in place card, swipe screen and your picks screen

class Place {
  final String id;
  final String name;
  final String area;
  final String address;
  final String imageUrl;
  final String? coverAsset;
  final double rating;
  final String review;
  // Words a search can match, such as 'moda', 'quiet' or 'brunch'
  final List<String> tags;

  const Place({
    required this.id,
    required this.name,
    required this.area,
    this.address = '',
    this.imageUrl = '',
    this.coverAsset,
    required this.rating,
    required this.review,
    this.tags = const [],
  });

  factory Place.fromJson(Map<String, dynamic> json) {
    final name = jsonString(json['name'], 'Unnamed place');
    final area = jsonString(json['area']);
    final id = json['id'];
    final coverAsset = json['coverAsset'];
    final tags = json['tags'];
    final rating = switch (json['rating']) {
      num value => value.toDouble(),
      String value => double.tryParse(value) ?? 0.0,
      _ => 0.0,
    };
    return Place(
      id: id is String
          ? id
          : '${Uri.encodeComponent(name)}/${Uri.encodeComponent(area)}',
      name: name,
      area: area,
      address: jsonString(json['address']),
      imageUrl: jsonString(json['imageUrl']),
      coverAsset: coverAsset is String ? coverAsset : null,
      rating: rating.isFinite ? rating : 0,
      review: jsonString(json['review']),
      tags: tags is List ? tags.whereType<String>().toList() : const [],
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'area': area,
    'address': address,
    'imageUrl': imageUrl,
    'coverAsset': coverAsset,
    'rating': rating,
    'review': review,
    'tags': tags,
  };
}

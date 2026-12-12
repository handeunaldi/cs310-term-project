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
    final name = json['name'] as String? ?? 'Unnamed place';
    final area = json['area'] as String? ?? '';
    return Place(
      id:
          json['id'] as String? ??
          '${Uri.encodeComponent(name)}/${Uri.encodeComponent(area)}',
      name: name,
      area: area,
      address: json['address'] as String? ?? '',
      imageUrl: json['imageUrl'] as String? ?? '',
      coverAsset: json['coverAsset'] as String?,
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      review: json['review'] as String? ?? '',
      tags: (json['tags'] as List<dynamic>? ?? [])
          .map((tag) => tag as String)
          .toList(),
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

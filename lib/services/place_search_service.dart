import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/place.dart';

// Finds places for a search text. The venues come from a local JSON file for
// now. A Google Places version only has to replace this class.
class PlaceSearchService {
  // Returns the places that fit the query, best rated first
  Future<List<Place>> search(String query) async {
    final places = await _loadPlaces();
    final keywords = _findKeywords(places, query);
    if (keywords.isEmpty) return [];

    final matches = places
        .where((place) => _hasAllKeywords(place, keywords))
        .toList();
    matches.sort((a, b) => b.rating.compareTo(a.rating));
    return matches;
  }

  // Reads the asset and converts its data into Place objects
  Future<List<Place>> _loadPlaces() async {
    final text = await rootBundle.loadString('assets/data/places.json');
    final data = jsonDecode(text) as List<dynamic>;
    return data.map((item) {
      return Place.fromJson(item as Map<String, dynamic>);
    }).toList();
  }

  // The tags written in the query: "Brunch in Moda" gives brunch and moda
  Set<String> _findKeywords(List<Place> places, String query) {
    final text = query.toUpperCase();
    final Set<String> keywords = {};
    for (final place in places) {
      for (final tag in place.tags) {
        if (text.contains(tag.toUpperCase())) {
          keywords.add(tag);
        }
      }
    }
    return keywords;
  }

  bool _hasAllKeywords(Place place, Set<String> keywords) {
    for (final keyword in keywords) {
      if (!place.tags.contains(keyword)) return false;
    }
    return true;
  }
}

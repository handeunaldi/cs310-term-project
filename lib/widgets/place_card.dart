import 'package:flutter/material.dart';

import '../models/place.dart';
import 'place_photo.dart';

class PlaceCard extends StatelessWidget {
  final Place place;
  final VoidCallback? onRemove;

  const PlaceCard({super.key, required this.place, this.onRemove});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Card(
      child: ListTile(
        leading: SizedBox(
          width: 56,
          height: 56,
          child: PlacePhoto(place: place),
        ),
        title: Text(place.name),
        subtitle: Text(place.area),
        trailing: onRemove == null
            ? null
            : IconButton(
                tooltip: 'Remove ${place.name}',
                icon: Icon(Icons.favorite, color: colors.primary),
                onPressed: onRemove,
              ),
      ),
    );
  }
}

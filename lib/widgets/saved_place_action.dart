import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/place.dart';
import '../providers/saved_picks_provider.dart';

Future<void> toggleSavedPlace(
  BuildContext context,
  Place place, {
  required bool saved,
}) async {
  final savedPicks = context.read<SavedPicksProvider>();
  final messenger = ScaffoldMessenger.of(context);
  String message;
  try {
    if (saved) {
      await savedPicks.remove(place.id);
      message = '${place.name} removed from your profile.';
    } else {
      await savedPicks.addAll([place]);
      message = '${place.name} added to your profile.';
    }
  } catch (_) {
    message = 'Could not update your profile. Try again.';
  }
  if (context.mounted) {
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

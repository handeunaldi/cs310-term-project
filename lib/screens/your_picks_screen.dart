import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/saved_picks_provider.dart';
import '../theme/app_spacing.dart';
import '../theme/text_styles.dart';
import '../widgets/place_card.dart';
import 'crews_screen.dart';

class YourPicksScreen extends StatelessWidget {
  final Set<String>? roundPlaceIds;

  const YourPicksScreen({super.key, this.roundPlaceIds});

  Future<void> _removePlace(BuildContext context, String placeId) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<SavedPicksProvider>().remove(placeId);
      if (context.mounted) {
        messenger.showSnackBar(const SnackBar(content: Text('Place removed.')));
      }
    } catch (_) {
      if (context.mounted) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Could not remove this place. Try again.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final savedPicks = context.watch<SavedPicksProvider>();
    final ids = roundPlaceIds;
    final picks = ids == null
        ? savedPicks.places
        : savedPicks.places.where((place) => ids.contains(place.id)).toList();
    final canShare = picks.isNotEmpty && !savedPicks.isSaving;

    final Widget content;
    if (savedPicks.isLoading) {
      content = const Center(child: CircularProgressIndicator());
    } else if (savedPicks.loadFailed) {
      content = Center(
        child: TextButton(
          onPressed: savedPicks.reload,
          child: const Text('Could not load your picks. Retry'),
        ),
      );
    } else if (picks.isEmpty) {
      content = const Center(child: Text('No picks yet. Keep swiping!'));
    } else {
      content = ListView.builder(
        itemCount: picks.length,
        itemBuilder: (context, index) {
          final place = picks[index];
          return PlaceCard(
            place: place,
            onRemove: () {
              if (!savedPicks.isSaving) _removePlace(context, place.id);
            },
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.large),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Your picks', style: AppTextStyles.appTitle),
            const SizedBox(height: AppSpacing.small),
            Expanded(child: content),
            const SizedBox(height: AppSpacing.medium),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: canShare
                    ? () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => CrewsScreen(
                            spotsToShare: picks,
                            returnToExploreAfterSharing: ids != null,
                          ),
                        ),
                      )
                    : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                ),
                child: const Text('Share with the crew'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

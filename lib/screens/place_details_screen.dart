import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/place.dart';
import '../providers/saved_picks_provider.dart';
import '../theme/app_spacing.dart';
import '../theme/text_styles.dart';
import '../widgets/place_photo.dart';
import 'crews_screen.dart';

// Opens when a saved place on a profile is tapped.
// On the user's own profile it can remove the place or share it.
// On someone else's profile it can save the place to the user's own profile.
class PlaceDetailsScreen extends StatelessWidget {
  final Place place;
  final bool canManage;

  const PlaceDetailsScreen({
    super.key,
    required this.place,
    this.canManage = false,
  });

  Future<void> _remove(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Remove ${place.name}?'),
        content: const Text('It will be removed from your profile.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    try {
      await context.read<SavedPicksProvider>().remove(place.id);
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text('${place.name} removed from your profile.')),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not remove this place. Try again.')),
      );
    }
  }

  void _share(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => CrewsScreen(spotsToShare: [place]),
      ),
    );
  }

  Future<void> _toggleSaved(BuildContext context, bool saved) async {
    final messenger = ScaffoldMessenger.of(context);
    final savedPicks = context.read<SavedPicksProvider>();
    try {
      if (saved) {
        await savedPicks.remove(place.id);
      } else {
        if (savedPicks.loadFailed) await savedPicks.reload();
        await savedPicks.addAll([place]);
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            saved
                ? '${place.name} removed from your profile.'
                : '${place.name} added to your profile.',
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not update your profile. Try again.')),
      );
    }
  }

  Widget _saveAction(BuildContext context) {
    final savedPicks = context.watch<SavedPicksProvider>();
    final saved = savedPicks.places.any((pick) => pick.id == place.id);
    final busy = savedPicks.isLoading || savedPicks.isSaving;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        AppSpacing.small,
        AppSpacing.medium,
        AppSpacing.medium,
      ),
      child: saved
          ? OutlinedButton.icon(
              onPressed: busy ? null : () => _toggleSaved(context, true),
              icon: const Icon(Icons.favorite),
              label: const Text('Saved to your profile'),
            )
          : FilledButton.icon(
              onPressed: busy ? null : () => _toggleSaved(context, false),
              icon: const Icon(Icons.favorite_border),
              label: const Text('Save to my profile'),
            ),
    );
  }

  Widget _actions(BuildContext context) {
    final savedPicks = context.watch<SavedPicksProvider>();
    final busy = savedPicks.isLoading || savedPicks.isSaving;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.medium,
        AppSpacing.small,
        AppSpacing.medium,
        AppSpacing.medium,
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: busy ? null : () => _remove(context),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Remove'),
            ),
          ),
          const SizedBox(width: AppSpacing.small),
          Expanded(
            child: FilledButton.icon(
              onPressed: () => _share(context),
              icon: const Icon(Icons.group_outlined),
              label: const Text('Share with a crew'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final location = [
      place.area,
      place.address,
    ].where((part) => part.isNotEmpty).join(' · ');

    return Scaffold(
      appBar: AppBar(title: Text(place.name)),
      bottomNavigationBar: SafeArea(
        child: canManage ? _actions(context) : _saveAction(context),
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.medium),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radius),
            child: SizedBox(height: 220, child: PlacePhoto(place: place)),
          ),
          const SizedBox(height: AppSpacing.medium),
          Text(place.name, style: AppTextStyles.appTitle),
          if (location.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                Icon(
                  Icons.place_outlined,
                  size: 18,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    location,
                    style: AppTextStyles.body.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.small),
          Row(
            children: [
              const Icon(Icons.star, color: Colors.amber, size: 20),
              const SizedBox(width: 4),
              Text(place.rating.toStringAsFixed(1), style: AppTextStyles.label),
            ],
          ),
          if (place.review.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.medium),
            Text('"${place.review}"', style: AppTextStyles.body),
          ],
          if (place.tags.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.medium),
            Wrap(
              spacing: AppSpacing.small,
              runSpacing: AppSpacing.small,
              children: [
                for (final tag in place.tags) Chip(label: Text(tag)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

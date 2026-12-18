import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/place.dart';
import '../providers/saved_picks_provider.dart';
import '../theme/app_spacing.dart';
import '../theme/text_styles.dart';
import '../widgets/place_card.dart';
import 'crews_screen.dart';

// Shows the places left after a round, or all the saved places from Profile
class YourPicksScreen extends StatefulWidget {
  // These are not saved until the user taps Add to profile
  final List<Place>? roundPlaces;

  const YourPicksScreen({super.key, this.roundPlaces});

  @override
  State<YourPicksScreen> createState() => _YourPicksScreenState();
}

class _YourPicksScreenState extends State<YourPicksScreen> {
  late List<Place> _roundPlaces;

  bool get _isRound => widget.roundPlaces != null;

  @override
  void initState() {
    super.initState();
    _roundPlaces = widget.roundPlaces ?? [];
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _removePlace(Place place) async {
    // After a round, only this list changes. The profile stays the same.
    if (_isRound) {
      setState(() {
        _roundPlaces = _roundPlaces.where((p) => p.id != place.id).toList();
      });
      return;
    }

    try {
      await context.read<SavedPicksProvider>().remove(place.id);
      if (mounted) _showMessage('Place removed.');
    } catch (_) {
      if (mounted) _showMessage('Could not remove this place. Try again.');
    }
  }

  Future<void> _addToProfile() async {
    final savedPicks = context.read<SavedPicksProvider>();
    try {
      if (savedPicks.loadFailed) await savedPicks.reload();
      await savedPicks.addAll(_roundPlaces);
      if (mounted) _showMessage('Added to your profile.');
    } catch (_) {
      if (mounted) _showMessage('Could not save your picks. Try again.');
    }
  }

  void _shareWithCrew(List<Place> picks) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => CrewsScreen(
          spotsToShare: picks,
          returnToExploreAfterSharing: _isRound,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final savedPicks = context.watch<SavedPicksProvider>();
    final picks = _isRound ? _roundPlaces : savedPicks.places;
    final busy = savedPicks.isLoading || savedPicks.isSaving;

    // True when every place on this list is already in the profile
    final savedIds = savedPicks.places.map((place) => place.id);
    final allSaved = picks.every((place) => savedIds.contains(place.id));

    final Widget content;
    if (!_isRound && savedPicks.isLoading) {
      content = const Center(child: CircularProgressIndicator());
    } else if (!_isRound && savedPicks.loadFailed) {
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
              if (!savedPicks.isSaving) _removePlace(place);
            },
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.large),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Your picks', style: AppTextStyles.appTitle),
              if (_isRound)
                Text(
                  'Add them to your profile or share them with a crew.',
                  style: TextStyle(color: colors.onSurfaceVariant),
                ),
              const SizedBox(height: AppSpacing.small),
              Expanded(child: content),
              const SizedBox(height: AppSpacing.medium),
              if (_isRound) ...[
                _PicksButton(
                  icon: allSaved ? Icons.check : Icons.favorite,
                  text: allSaved && picks.isNotEmpty
                      ? 'Added to profile'
                      : 'Add to profile',
                  onPressed: allSaved || busy ? null : _addToProfile,
                ),
                const SizedBox(height: AppSpacing.small),
              ],
              _PicksButton(
                icon: Icons.group_outlined,
                text: 'Share with the crew',
                filled: !_isRound,
                onPressed: picks.isEmpty || busy
                    ? null
                    : () => _shareWithCrew(picks),
              ),
              if (_isRound) ...[
                const SizedBox(height: AppSpacing.small),
                _PicksButton(
                  icon: Icons.home_outlined,
                  text: 'Done',
                  filled: true,
                  onPressed: () => Navigator.pushNamed(context, '/home'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// One of the buttons under the list
class _PicksButton extends StatelessWidget {
  final IconData icon;
  final String text;
  final bool filled;
  final void Function()? onPressed;

  const _PicksButton({
    required this.icon,
    required this.text,
    required this.onPressed,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: filled ? colors.primary : colors.surface,
          foregroundColor: filled ? colors.onPrimary : colors.primary,
          elevation: 3,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: AppSpacing.small),
            Text(text),
          ],
        ),
      ),
    );
  }
}

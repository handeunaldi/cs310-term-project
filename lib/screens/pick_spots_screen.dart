import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/elimination.dart';
import '../models/place.dart';
import '../providers/place_search_provider.dart';
import '../providers/saved_picks_provider.dart';
import '../theme/app_spacing.dart';
import '../theme/text_styles.dart';
import '../widgets/place_photo.dart';
import 'your_picks_screen.dart';

// Shows the search results, or the loading, empty or error state
class PickSpotsScreen extends StatelessWidget {
  final List<Place>? crewPlaces;
  final Future<void> Function(List<Place>)? saveCrewVote;

  const PickSpotsScreen({super.key}) : crewPlaces = null, saveCrewVote = null;

  const PickSpotsScreen.forCrew({
    super.key,
    required List<Place> places,
    required this.saveCrewVote,
  }) : crewPlaces = places;

  @override
  Widget build(BuildContext context) {
    final places = crewPlaces;
    if (places != null) {
      if (places.isEmpty) {
        return Scaffold(
          appBar: AppBar(title: const Text('Select your place')),
          body: const Center(child: Text('No crew places to select.')),
        );
      }
      return _EliminationView(places: places, saveCrewVote: saveCrewVote);
    }
    final search = context.watch<PlaceSearchProvider>();

    final Widget content;
    if (search.isLoading) {
      content = const Center(child: CircularProgressIndicator());
    } else if (search.errorMessage != null) {
      content = _Message(
        icon: Icons.cloud_off,
        title: 'Could not load spots',
        text: search.errorMessage!,
        buttonText: 'Back to Home',
        onPressed: () => Navigator.pop(context),
      );
    } else if (search.results.isEmpty) {
      content = _Message(
        icon: Icons.search_off,
        title: 'No spots found',
        text:
            'Nothing matches "${search.query}". '
            'Try another area or fewer words.',
        buttonText: 'New search',
        onPressed: () => Navigator.pop(context),
      );
    } else {
      return _EliminationView(places: search.results);
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick your spots', style: AppTextStyles.label),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.large),
          child: content,
        ),
      ),
    );
  }
}

// Goes through the places round by round
class _EliminationView extends StatefulWidget {
  final List<Place> places;
  final Future<void> Function(List<Place>)? saveCrewVote;

  const _EliminationView({required this.places, this.saveCrewVote});

  @override
  State<_EliminationView> createState() => _EliminationViewState();
}

class _EliminationViewState extends State<_EliminationView> {
  late Elimination _game;
  bool _finishing = false;

  // How far the card was dragged to the side
  double _dragX = 0;
  static const double _swipeDistance = 100;

  // True while the card moves by itself
  bool _moving = false;

  // The color over a new photo. It goes from 1 (solid) to 0 (invisible).
  double _cover = 0;
  bool _lastLiked = false;

  @override
  void initState() {
    super.initState();
    _game = Elimination(widget.places);
  }

  Future<void> _done() async {
    if (_finishing || _moving) return;
    final picks = _game.remaining;
    final saveCrewVote = widget.saveCrewVote;
    setState(() => _finishing = true);

    try {
      if (saveCrewVote != null) {
        await saveCrewVote(picks);
        if (mounted) Navigator.pop(context, true);
        return;
      }
      final savedPicks = context.read<SavedPicksProvider>();
      if (savedPicks.loadFailed) await savedPicks.reload();
      await savedPicks.addAll(picks);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Your picks were saved.')));
      Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => YourPicksScreen(
            roundPlaceIds: picks.map((place) => place.id).toSet(),
          ),
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saveCrewVote == null
                ? 'Could not save your picks. Try again.'
                : 'Could not save your crew vote. Try again.',
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _finishing = false);
    }
  }

  // Moves the card to the target in small steps
  Future<void> _slideTo(double target) async {
    final step = (target - _dragX) / 10;
    for (int i = 0; i < 10; i++) {
      await Future.delayed(const Duration(milliseconds: 16));
      if (!mounted) return;
      setState(() => _dragX += step);
    }
  }

  // The card leaves the screen, then the next photo appears slowly
  Future<void> _choose(bool liked, double width) async {
    if (_finishing || _moving) return;
    _moving = true;
    await _slideTo(liked ? width : -width);
    if (!mounted) return;

    setState(() {
      if (liked) {
        _game.like();
      } else {
        _game.skip();
      }
      _lastLiked = liked;
      _dragX = 0;
      _cover = 1;
    });

    for (int i = 14; i >= 0; i--) {
      await Future.delayed(const Duration(milliseconds: 16));
      if (!mounted) return;
      setState(() => _cover = i / 15);
    }
    _moving = false;
  }

  // Right is like, left is skip. A short swipe puts the card back.
  Future<void> _endSwipe(double width) async {
    if (_finishing || _moving) return;
    if (_dragX > _swipeDistance) {
      await _choose(true, width);
    } else if (_dragX < -_swipeDistance) {
      await _choose(false, width);
    } else {
      _moving = true;
      await _slideTo(0);
      _moving = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_game.isRoundOver) return _buildCards();

    final remaining = _game.remaining;
    if (remaining.length == 1) return _buildWinner(remaining.first);
    return _buildRoundOver(remaining);
  }

  // Green to the right, red to the left. It gets stronger as the card moves,
  // up to the given opacity (0 is invisible, 1 is solid).
  Color _glowColor(double maxOpacity) {
    double distance = _dragX;
    if (distance < 0) distance = -distance;
    if (distance > 200) distance = 200;

    final opacity = maxOpacity * distance / 200;
    if (_dragX > 0) return Color.fromRGBO(76, 175, 80, opacity);
    return Color.fromRGBO(244, 67, 54, opacity);
  }

  // The same color as the glow behind the last card
  Color _coverColor() {
    if (_lastLiked) return Color.fromRGBO(38, 88, 40, _cover);
    return Color.fromRGBO(122, 34, 27, _cover);
  }

  // The current card, with the buttons over it
  Widget _buildCards() {
    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return Stack(
            children: [
              // These are behind the card and come out when it moves away
              Container(color: _glowColor(0.5)),
              const Positioned(
                left: AppSpacing.large,
                top: 0,
                bottom: 0,
                child: _SwipeLabel(icon: Icons.favorite, text: 'LIKE'),
              ),
              const Positioned(
                right: AppSpacing.large,
                top: 0,
                bottom: 0,
                child: _SwipeLabel(icon: Icons.close, text: 'SKIP'),
              ),
              Positioned(
                left: _dragX,
                right: -_dragX,
                top: 0,
                bottom: 0,
                child: GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    if (_finishing || _moving) return;
                    setState(() => _dragX += details.delta.dx);
                  },
                  onHorizontalDragEnd: (details) => _endSwipe(width),
                  child: Stack(
                    children: [
                      _SpotCard(place: _game.current),
                      Container(color: _glowColor(0.35)),
                      Container(color: _coverColor()),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: _TopBar(
                  text:
                      'Round ${_game.round} · '
                      '${_game.seen + 1} / ${_game.total} spots',
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.large),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Each button is on the side where its sign comes out
                        _RoundButton(
                          icon: Icons.favorite,
                          color: Colors.green,
                          tooltip: 'Like',
                          onPressed: _finishing
                              ? null
                              : () => _choose(true, width),
                        ),
                        _buildDoneButton(),
                        _RoundButton(
                          icon: Icons.close,
                          color: Colors.red,
                          tooltip: 'Skip',
                          onPressed: _finishing
                              ? null
                              : () => _choose(false, width),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // One place is left
  Widget _buildWinner(Place winner) {
    return Scaffold(
      body: Stack(
        children: [
          _SpotCard(place: winner),
          Container(color: _coverColor()),
          const Positioned(
            left: 0,
            right: 0,
            top: 0,
            child: _TopBar(text: 'We have a winner!'),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.large),
                child: Center(child: _buildDoneButton()),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Every card of the round was seen, and zero or several places are left
  Widget _buildRoundOver(List<Place> remaining) {
    final Widget message;
    if (remaining.isEmpty) {
      message = _Message(
        icon: Icons.heart_broken_outlined,
        title: 'No spots left',
        text: 'You skipped every spot in this round.',
        buttonText: 'Start over',
        onPressed: () => setState(() => _game = Elimination(widget.places)),
      );
    } else {
      message = _Message(
        icon: Icons.emoji_events_outlined,
        title: 'Round ${_game.round} is over',
        text:
            '${remaining.length} spots are left. Play another round to narrow '
            'them down, or tap Done to keep them all.',
        buttonText: 'Start round ${_game.round + 1}',
        onPressed: _finishing ? null : () => setState(_game.startNextRound),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pick your spots', style: AppTextStyles.label),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.large),
          child: Column(
            children: [
              Expanded(child: message),
              if (remaining.isNotEmpty || widget.saveCrewVote != null)
                _buildDoneButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDoneButton() {
    final colors = Theme.of(context).colorScheme;
    final canSaveEmptyVote = widget.saveCrewVote != null && _game.isRoundOver;
    final canSave =
        !_finishing && (_game.remaining.isNotEmpty || canSaveEmptyVote);
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: canSave ? _done : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
        ),
        child: Text(_finishing ? 'Saving…' : 'Done'),
      ),
    );
  }
}

// Back button and a short text over the photo
class _TopBar extends StatelessWidget {
  final String text;

  const _TopBar({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black54,
      child: SafeArea(
        bottom: false,
        child: Row(
          children: [
            IconButton(
              tooltip: 'Back',
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            Expanded(
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// The sign behind the card that the swipe uncovers
class _SwipeLabel extends StatelessWidget {
  final IconData icon;
  final String text;

  const _SwipeLabel({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 56, color: Colors.white),
        Text(
          text,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}

// The round Skip and Like buttons
class _RoundButton extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String tooltip;
  final void Function()? onPressed;

  const _RoundButton({
    required this.icon,
    required this.color,
    required this.tooltip,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: IconButton(
        tooltip: tooltip,
        icon: Icon(icon, size: 32, color: color),
        onPressed: onPressed,
      ),
    );
  }
}

// An icon, a short explanation and one button
class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final String buttonText;
  final void Function()? onPressed;

  const _Message({
    required this.icon,
    required this.title,
    required this.text,
    required this.buttonText,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: Colors.grey),
            const SizedBox(height: AppSpacing.medium),
            Text(
              title,
              textAlign: TextAlign.center,
              style: AppTextStyles.appTitle,
            ),
            const SizedBox(height: AppSpacing.small),
            Text(text, textAlign: TextAlign.center, style: AppTextStyles.body),
            const SizedBox(height: AppSpacing.medium),
            OutlinedButton(onPressed: onPressed, child: Text(buttonText)),
          ],
        ),
      ),
    );
  }
}

// One spot: the photo fills the screen, the details are at the bottom
class _SpotCard extends StatelessWidget {
  final Place place;

  const _SpotCard({required this.place});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        PlacePhoto(place: place),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: Container(
            color: Colors.black54,
            // The large bottom space is for the buttons
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.large,
              AppSpacing.medium,
              AppSpacing.large,
              136,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        place.name,
                        style: const TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const Icon(Icons.star, color: Colors.amber),
                    const SizedBox(width: 4),
                    Text(
                      '${place.rating}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  place.area,
                  style: const TextStyle(fontSize: 15, color: Colors.white),
                ),
                if (place.address.isNotEmpty)
                  Text(
                    place.address,
                    style: const TextStyle(fontSize: 13, color: Colors.white),
                  ),
                const SizedBox(height: AppSpacing.small),
                Text(
                  place.review,
                  style: const TextStyle(fontSize: 15, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/crew.dart';
import '../models/place.dart';
import '../providers/auth_provider.dart';
import '../providers/crew_provider.dart';
import '../theme/app_spacing.dart';
import '../theme/text_styles.dart';
import '../widgets/crew_code_sheet.dart';
import '../widgets/crew_icons.dart';
import '../widgets/crew_name_dialog.dart';
import '../widgets/place_photo.dart';
import 'pick_spots_screen.dart';

class CrewDetailsScreen extends StatefulWidget {
  final String crewId;

  const CrewDetailsScreen({super.key, required this.crewId});

  @override
  State<CrewDetailsScreen> createState() => _CrewDetailsScreenState();
}

class _CrewDetailsScreenState extends State<CrewDetailsScreen> {
  bool _working = false;

  void _message(String text) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Future<void> _updateCrew(
    Future<void> Function() update, {
    required String success,
    required String failure,
  }) async {
    if (_working) return;
    setState(() => _working = true);
    try {
      await update();
      _message(success);
    } catch (_) {
      _message(failure);
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  Future<void> _rename(Crew crew) async {
    final provider = context.read<CrewProvider>();
    final name = await showDialog<String>(
      context: context,
      builder: (_) => CrewNameDialog(store: provider, crew: crew),
    );
    if (name == null || name == crew.name || !mounted) return;
    await _updateCrew(
      () => provider.rename(crew, name),
      success: 'Crew renamed.',
      failure: 'Could not rename the crew. Please try again.',
    );
  }

  Future<void> _delete(Crew crew) async {
    final provider = context.read<CrewProvider>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Delete ${crew.name}?'),
        content: const Text(
          'This removes the crew, its places and its votes for every member.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _updateCrew(
      () async {
        await provider.delete(crew);
        if (mounted && ModalRoute.of(context)?.isCurrent == true) {
          Navigator.pop(context);
        }
      },
      success: 'Crew deleted.',
      failure: 'Could not delete the crew. Please try again.',
    );
  }

  Future<void> _openVote(Crew crew) async {
    final provider = context.read<CrewProvider>();
    final memberName = context.read<AuthProvider>().user?.displayName;
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => PickSpotsScreen.forCrew(
          places: crew.activeSpotIds.map(crew.placeFor).toList(),
          saveCrewVote: (picks) => provider.saveVote(crew, picks, memberName),
        ),
      ),
    );
    if (saved == true) _message('Crew vote saved.');
  }

  Widget _actions(Crew crew, {required bool isOwner}) {
    final hasInvite = crew.inviteCode.isNotEmpty;
    final slots = 2 + (hasInvite ? 1 : 0) + (isOwner ? 2 : 0);
    const gap = AppSpacing.small;

    return LayoutBuilder(
      builder: (_, constraints) {
        final side = min(
          84.0,
          (constraints.maxWidth - (slots - 1) * gap) / slots,
        );
        return Row(
          mainAxisAlignment: isOwner
              ? MainAxisAlignment.start
              : MainAxisAlignment.center,
          children: [
            _CrewActionButton(
              size: Size(side * 2 + gap, side),
              icon: Icons.shuffle,
              label: 'Select your place',
              onPressed: _working || crew.activeSpotIds.isEmpty
                  ? null
                  : () => _openVote(crew),
            ),
            if (hasInvite) ...[
              const SizedBox(width: gap),
              _CrewActionButton(
                size: Size.square(side),
                icon: Icons.person_add_alt_1_outlined,
                label: 'Invite',
                onPressed: _working
                    ? null
                    : () => CrewCodeSheet.show(context, crew),
              ),
            ],
            if (isOwner) ...[
              const SizedBox(width: gap),
              _CrewActionButton(
                size: Size.square(side),
                icon: Icons.edit_outlined,
                label: 'Rename',
                onPressed: _working ? null : () => _rename(crew),
              ),
              const SizedBox(width: gap),
              _CrewActionButton(
                size: Size.square(side),
                icon: Icons.delete_outline,
                label: 'Delete',
                onPressed: _working ? null : () => _delete(crew),
              ),
            ],
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CrewProvider>();
    final crew = provider.findCrew(widget.crewId);
    if (provider.isLoading || provider.loadFailed || crew == null) {
      return _UnavailableCrew(provider: provider);
    }
    final voted = crew.memberIds.where(crew.votes.containsKey).length;
    return Scaffold(
      appBar: AppBar(title: Text(crew.name)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.large),
        children: [
          const Text('Crew results', style: AppTextStyles.appTitle),
          Text('$voted of ${crew.memberIds.length} voted in the crew round'),
          const SizedBox(height: AppSpacing.small),
          _CrewResults(crew: crew),
          const SizedBox(height: AppSpacing.medium),
          _actions(crew, isOwner: crew.ownerId == provider.userId),
          const SizedBox(height: AppSpacing.medium),
          const Text('Crew icon', style: AppTextStyles.label),
          const Text('Only you see the icon you choose.'),
          const SizedBox(height: AppSpacing.small),
          CrewIconPicker(crewId: crew.id),
          const SizedBox(height: AppSpacing.medium),
          const Text('Member selections', style: AppTextStyles.label),
          for (final entry in crew.memberIds.indexed)
            _MemberSelectionTile(
              crew: crew,
              memberId: entry.$2,
              position: entry.$1 + 1,
              isCurrentUser: entry.$2 == provider.userId,
            ),
          if (crew.earlierPlaces.isNotEmpty)
            _MemberSelectionTile(
              crew: crew,
              memberId: null,
              position: 0,
              isCurrentUser: false,
            ),
        ],
      ),
    );
  }
}

class _CrewActionButton extends StatelessWidget {
  final Size size;
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  const _CrewActionButton({
    required this.size,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size.width,
      height: size.height,
      child: FilledButton(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(AppSpacing.radius)),
          ),
        ),
        onPressed: onPressed,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(fontSize: 11),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _CrewResults extends StatefulWidget {
  final Crew crew;

  const _CrewResults({required this.crew});

  @override
  State<_CrewResults> createState() => _CrewResultsState();
}

class _CrewResultsState extends State<_CrewResults> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final crew = widget.crew;
    final results = crew.voteCounts().entries.toList()
      ..sort((first, second) {
        final byVotes = second.value.compareTo(first.value);
        return byVotes == 0
            ? crew
                  .placeFor(first.key)
                  .name
                  .compareTo(crew.placeFor(second.key).name)
            : byVotes;
      });
    if (results.isEmpty) {
      return const Text('Share places from Your Picks to start a crew vote.');
    }
    const visibleRows = 4;
    const rowHeight = 64.0;
    return SizedBox(
      height: min(results.length, visibleRows) * rowHeight,
      child: Scrollbar(
        controller: _scrollController,
        thumbVisibility: results.length > visibleRows,
        child: ListView.builder(
          primary: false,
          controller: _scrollController,
          padding: const EdgeInsets.only(right: AppSpacing.small),
          itemExtent: rowHeight,
          itemCount: results.length,
          itemBuilder: (context, index) {
            final result = results[index];
            final place = crew.placeFor(result.key);
            final total = result.value;
            return Card(
              child: ListTile(
                leading: _PlaceThumbnail(place: place),
                title: Text(
                  place.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing: Text(
                  '$total ${total == 1 ? 'vote' : 'votes'}',
                  style: AppTextStyles.label,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _MemberSelectionTile extends StatelessWidget {
  final Crew crew;
  final String? memberId;
  final int position;
  final bool isCurrentUser;

  const _MemberSelectionTile({
    required this.crew,
    required this.memberId,
    required this.position,
    required this.isCurrentUser,
  });

  @override
  Widget build(BuildContext context) {
    final id = memberId;
    final added = id == null ? crew.earlierPlaces : crew.additionsFor(id);
    final vote = crew.votes[id];
    final visibleVotes =
        vote?.spotIds.where(crew.activeSpotIds.contains).toList() ?? [];
    final name = crew.additions[id]?.memberName ?? vote?.memberName ?? '';
    final String title;
    if (id == null) {
      title = 'Earlier additions';
    } else if (name.isEmpty || name == 'Crew member') {
      title = isCurrentUser ? 'You' : 'Member $position';
    } else {
      title = isCurrentUser ? '$name (you)' : name;
    }
    final preview = added.isNotEmpty ? added : visibleVotes;
    return Card(
      child: ListTile(
        leading: preview.isEmpty
            ? const CircleAvatar(child: Icon(Icons.person_outline))
            : _PlaceThumbnail(place: crew.placeFor(preview.first)),
        title: Text(title),
        subtitle: Text(
          id == null
              ? '${added.length} added'
              : '${added.length} added · ${visibleVotes.length} selected',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push<void>(
          context,
          MaterialPageRoute(
            builder: (_) => _MemberPlacesScreen(
              crewId: crew.id,
              memberId: id,
              title: title,
            ),
          ),
        ),
      ),
    );
  }
}

class _MemberPlacesScreen extends StatefulWidget {
  final String crewId;
  final String? memberId;
  final String title;

  const _MemberPlacesScreen({
    required this.crewId,
    required this.memberId,
    required this.title,
  });

  @override
  State<_MemberPlacesScreen> createState() => _MemberPlacesScreenState();
}

class _MemberPlacesScreenState extends State<_MemberPlacesScreen> {
  bool _removing = false;

  Future<void> _remove(Crew crew, String spotId) async {
    final provider = context.read<CrewProvider>();
    final memberName = context.read<AuthProvider>().user?.displayName;
    setState(() => _removing = true);
    try {
      await provider.removeAddition(crew, spotId, memberName);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Place removed from your additions.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not remove the place. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _removing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CrewProvider>();
    final crew = provider.findCrew(widget.crewId);
    if (provider.isLoading || provider.loadFailed || crew == null) {
      return _UnavailableCrew(provider: provider);
    }
    final id = widget.memberId;
    final added = id == null ? crew.earlierPlaces : crew.additionsFor(id);
    final active = crew.activeSpotIds;
    final voted = crew.votes[id]?.spotIds.where(active.contains).toList() ?? [];
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.large),
        children: [
          const Text('Added places', style: AppTextStyles.label),
          if (added.isEmpty) const Text('No places added yet.'),
          for (final spotId in added)
            Card(
              child: ListTile(
                leading: _PlaceThumbnail(place: crew.placeFor(spotId)),
                title: Text(crew.placeFor(spotId).name),
                trailing: id == provider.userId
                    ? IconButton(
                        tooltip: 'Remove ${crew.placeFor(spotId).name}',
                        onPressed: _removing
                            ? null
                            : () => _remove(crew, spotId),
                        icon: const Icon(Icons.remove_circle_outline),
                      )
                    : null,
              ),
            ),
          if (id != null) ...[
            const SizedBox(height: AppSpacing.medium),
            const Text('Crew vote', style: AppTextStyles.label),
            if (voted.isEmpty)
              const Text('No places selected in the crew vote.'),
            for (final spotId in voted)
              ListTile(
                leading: _PlaceThumbnail(place: crew.placeFor(spotId)),
                title: Text(crew.placeFor(spotId).name),
              ),
          ],
        ],
      ),
    );
  }
}

class _PlaceThumbnail extends StatelessWidget {
  final Place place;

  const _PlaceThumbnail({required this.place});

  @override
  Widget build(BuildContext context) {
    return SizedBox(width: 44, height: 44, child: PlacePhoto(place: place));
  }
}

class _UnavailableCrew extends StatelessWidget {
  final CrewProvider provider;

  const _UnavailableCrew({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Crew')),
      body: Center(
        child: provider.isLoading
            ? const CircularProgressIndicator()
            : provider.loadFailed
            ? TextButton(
                onPressed: provider.reload,
                child: const Text('Could not load crew. Retry'),
              )
            : const Text('This crew is unavailable.'),
      ),
    );
  }
}

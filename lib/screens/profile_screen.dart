import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/crew.dart';
import '../providers/crew_provider.dart';
import '../providers/explore_provider.dart';
import '../providers/friends_provider.dart';
import '../models/place.dart';
import '../models/public_profile.dart';
import '../providers/auth_provider.dart';
import '../providers/saved_picks_provider.dart';
import '../providers/theme_provider.dart';
import '../services/auth_service.dart';
import '../theme/app_spacing.dart';
import '../theme/text_styles.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/crew_list_tile.dart';
import '../widgets/place_photo.dart';
import 'place_details_screen.dart';

class ProfileScreen extends StatelessWidget {
  final String? publicProfileId;

  const ProfileScreen({super.key, this.publicProfileId});

  Future<void> _signOut(BuildContext context) async {
    try {
      await context.read<AuthService>().signOut();
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(AuthService.errorMessage(error))));
    }
  }

  Future<void> _changeTheme(BuildContext context, ThemeMode mode) async {
    try {
      await context.read<ThemeProvider>().setMode(mode);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not save the theme. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final id = publicProfileId;
    final explore = context.watch<ExploreProvider>();
    final feed = id == null ? null : explore;
    final demo = feed?.profiles
        .where((profile) => profile.id == id)
        .firstOrNull;
    if (id != null && demo == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: Center(
          child: feed!.isLoading
              ? const CircularProgressIndicator()
              : feed.loadFailed
              ? TextButton(
                  onPressed: feed.reload,
                  child: const Text('Could not load profile. Retry'),
                )
              : const Text('This profile is unavailable.'),
        ),
      );
    }
    final user = demo == null ? context.watch<AuthProvider>().user : null;
    final theme = demo == null ? context.watch<ThemeProvider>() : null;
    final name =
        demo?.name ?? user?.displayName ?? user?.email ?? 'Your profile';
    final initials = name
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .take(2)
        .map((word) => word.characters.first)
        .join()
        .toUpperCase();
    final savedPicks = demo == null
        ? context.watch<SavedPicksProvider>()
        : null;
    final savedSpots =
        demo?.savedSpots ?? savedPicks?.places ?? const <Place>[];
    final crewProvider = demo == null ? context.watch<CrewProvider>() : null;
    final visibleCrews = crewProvider?.crews ?? const <Crew>[];
    final savedPreview = savedSpots.take(3).toList();
    final friends = context.watch<FriendsProvider>();
    final friendProfiles = demo == null
        ? explore.profiles
              .where((profile) => friends.isFriend(profile.id))
              .toList()
        : const <PublicProfile>[];

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.large),
              child: Row(
                mainAxisAlignment: demo == null
                    ? MainAxisAlignment.end
                    : MainAxisAlignment.start,
                children: [
                  if (theme != null) ...[
                    PopupMenuButton<ThemeMode>(
                      tooltip: 'Theme',
                      icon: const Icon(Icons.brightness_6_outlined),
                      enabled: !theme.isSaving,
                      initialValue: theme.mode,
                      onSelected: (mode) => _changeTheme(context, mode),
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: ThemeMode.system,
                          child: Text('System'),
                        ),
                        PopupMenuItem(
                          value: ThemeMode.light,
                          child: Text('Light'),
                        ),
                        PopupMenuItem(
                          value: ThemeMode.dark,
                          child: Text('Dark'),
                        ),
                      ],
                    ),
                    IconButton(
                      tooltip: 'Log out',
                      icon: const Icon(Icons.logout),
                      onPressed: () => _signOut(context),
                    ),
                  ] else
                    const BackButton(),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.large,
                ),
                children: [
                  Center(
                    child: Column(
                      children: [
                        CircleAvatar(
                          radius: 40,
                          backgroundColor: demo == null
                              ? colors.primary
                              : Color(demo.avatarColor),
                          foregroundColor: demo == null
                              ? colors.onPrimary
                              : Colors.white,
                          child: Text(
                            demo?.initials ?? initials,
                            style: AppTextStyles.appTitle,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.medium),
                        Text(
                          name,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (demo != null) ...[
                          Text(
                            '@${demo.username}',
                            style: AppTextStyles.small.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.medium),
                          _FriendButton(profile: demo),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.large),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _StatItem(value: savedSpots.length, label: 'Liked'),
                      if (crewProvider != null &&
                          !crewProvider.isLoading &&
                          !crewProvider.loadFailed)
                        _StatItem(value: visibleCrews.length, label: 'Crews'),
                      if (demo == null &&
                          !friends.isLoading &&
                          !friends.loadFailed)
                        _StatItem(
                          value: friends.friendIds.length,
                          label: 'Friends',
                        ),
                      if (demo != null)
                        _StatItem(value: demo.visited, label: 'Visited'),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.large),
                  if (crewProvider != null) ...[
                    const Text('Crews', style: AppTextStyles.label),
                    const SizedBox(height: AppSpacing.small),
                    if (crewProvider.isLoading)
                      const LinearProgressIndicator()
                    else if (crewProvider.loadFailed)
                      TextButton(
                        onPressed: crewProvider.reload,
                        child: const Text('Could not load crews. Retry'),
                      )
                    else if (visibleCrews.isEmpty)
                      const Text('No crews yet.'),
                    for (final (index, crew) in visibleCrews.indexed)
                      CrewListTile(
                        crew: crew,
                        index: index,
                        onTap: () => Navigator.pushNamed(context, '/crews'),
                      ),
                  ],
                  if (demo == null) ...[
                    const SizedBox(height: AppSpacing.medium),
                    const Text('Friends', style: AppTextStyles.label),
                    const SizedBox(height: AppSpacing.small),
                    if (friends.isLoading || explore.isLoading)
                      const LinearProgressIndicator()
                    else if (friends.loadFailed || explore.loadFailed)
                      TextButton(
                        onPressed: friends.loadFailed
                            ? friends.reload
                            : explore.reload,
                        child: const Text('Could not load friends. Retry'),
                      )
                    else if (friendProfiles.isEmpty)
                      const Text('No friends yet. Find people in Explore.')
                    else
                      SizedBox(
                        height: 84,
                        child: ListView.separated(
                          scrollDirection: Axis.horizontal,
                          itemCount: friendProfiles.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(width: AppSpacing.small),
                          itemBuilder: (context, index) => _FriendAvatar(
                            profile: friendProfiles[index],
                          ),
                        ),
                      ),
                  ],
                  const SizedBox(height: AppSpacing.medium),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Saved', style: AppTextStyles.label),
                      TextButton(
                        onPressed: () {
                          if (demo == null) {
                            Navigator.pushNamed(context, '/picks');
                          } else {
                            Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    _SavedSpotsScreen(profileId: demo.id),
                              ),
                            );
                          }
                        },
                        child: const Text('See all'),
                      ),
                    ],
                  ),
                  if (savedPicks?.isLoading ?? false)
                    const LinearProgressIndicator()
                  else if (savedPicks?.loadFailed ?? false)
                    TextButton(
                      onPressed: savedPicks?.reload,
                      child: const Text('Could not load saved places. Retry'),
                    )
                  else if (savedSpots.isEmpty)
                    const Text('No saved places yet.'),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (index, place) in savedPreview.indexed) ...[
                        if (index > 0) const SizedBox(width: AppSpacing.small),
                        Expanded(
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _openPlace(
                              context,
                              place,
                              canManage: demo == null,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(12),
                                      child: SizedBox(
                                        height: 90,
                                        child: PlacePhoto(place: place),
                                      ),
                                    ),
                                    if (demo != null)
                                      Positioned(
                                        top: 4,
                                        right: 4,
                                        child: _SaveHeart(place: place),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(place.name, style: AppTextStyles.label),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: AppSpacing.large),
                ],
              ),
            ),
            AppBottomNav(currentIndex: demo == null ? 2 : 0),
          ],
        ),
      ),
    );
  }
}

void _openPlace(BuildContext context, Place place, {bool canManage = false}) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => PlaceDetailsScreen(place: place, canManage: canManage),
    ),
  );
}

// Saves a place from someone else's profile to the user's own picks
class _SaveHeart extends StatelessWidget {
  final Place place;

  const _SaveHeart({required this.place});

  Future<void> _toggle(BuildContext context, bool saved) async {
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

  @override
  Widget build(BuildContext context) {
    final savedPicks = context.watch<SavedPicksProvider>();
    final saved = savedPicks.places.any((pick) => pick.id == place.id);
    final busy = savedPicks.isLoading || savedPicks.isSaving;
    return Material(
      color: Colors.black45,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: busy ? null : () => _toggle(context, saved),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Icon(
            saved ? Icons.favorite : Icons.favorite_border,
            size: 18,
            color: Colors.white,
            semanticLabel: saved ? 'Remove ${place.name}' : 'Save ${place.name}',
          ),
        ),
      ),
    );
  }
}

class _FriendButton extends StatelessWidget {
  final PublicProfile profile;

  const _FriendButton({required this.profile});

  Future<void> _toggle(BuildContext context, bool isFriend) async {
    final messenger = ScaffoldMessenger.of(context);
    final friends = context.read<FriendsProvider>();
    if (isFriend) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text('Remove ${profile.firstName} from your friends?'),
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
      if (confirmed != true) return;
    }
    try {
      if (isFriend) {
        await friends.remove(profile);
      } else {
        await friends.add(profile);
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            isFriend
                ? '${profile.firstName} removed from your friends.'
                : 'You and ${profile.firstName} are now friends.',
          ),
        ),
      );
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not update friends. Try again.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final friends = context.watch<FriendsProvider>();
    if (friends.loadFailed) {
      return TextButton(
        onPressed: friends.reload,
        child: const Text('Could not load friends. Retry'),
      );
    }
    final isFriend = friends.isFriend(profile.id);
    final busy = friends.isLoading || friends.isSaving;
    return isFriend
        ? OutlinedButton.icon(
            onPressed: busy ? null : () => _toggle(context, true),
            icon: const Icon(Icons.check),
            label: const Text('Friends'),
          )
        : FilledButton.icon(
            onPressed: busy ? null : () => _toggle(context, false),
            icon: const Icon(Icons.person_add_alt_1),
            label: const Text('Add friend'),
          );
  }
}

class _FriendAvatar extends StatelessWidget {
  final PublicProfile profile;

  const _FriendAvatar({required this.profile});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => ProfileScreen(publicProfileId: profile.id),
        ),
      ),
      child: SizedBox(
        width: 64,
        child: Column(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: Color(profile.avatarColor),
              foregroundColor: Colors.white,
              child: Text(profile.initials, style: AppTextStyles.label),
            ),
            const SizedBox(height: 4),
            Text(
              profile.firstName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTextStyles.small,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatItem extends StatelessWidget {
  final int value;
  final String label;

  const _StatItem({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          '$value',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: AppTextStyles.small.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SavedSpotsScreen extends StatelessWidget {
  final String profileId;

  const _SavedSpotsScreen({required this.profileId});

  // Adds the place to the user's own picks, or removes it
  Future<void> _toggleSaved(
    BuildContext context,
    Place place,
    bool saved,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    final savedPicks = context.read<SavedPicksProvider>();
    String message;
    try {
      if (saved) {
        await savedPicks.remove(place.id);
        message = '${place.name} removed from your profile.';
      } else {
        if (savedPicks.loadFailed) await savedPicks.reload();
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

  Widget _heartButton(BuildContext context, Place place) {
    final savedPicks = context.watch<SavedPicksProvider>();
    final saved = savedPicks.places.any((pick) => pick.id == place.id);
    return IconButton(
      tooltip: saved ? 'Remove ${place.name}' : 'Save ${place.name}',
      icon: Icon(
        saved ? Icons.favorite : Icons.favorite_border,
        color: Theme.of(context).colorScheme.primary,
      ),
      onPressed: savedPicks.isLoading || savedPicks.isSaving
          ? null
          : () => _toggleSaved(context, place, saved),
    );
  }

  @override
  Widget build(BuildContext context) {
    final feed = context.watch<ExploreProvider>();
    final profile = feed.profiles
        .where((entry) => entry.id == profileId)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('Saved spots')),
      body: feed.isLoading
          ? const Center(child: CircularProgressIndicator())
          : feed.loadFailed
          ? Center(
              child: TextButton(
                onPressed: feed.reload,
                child: const Text('Could not load saved spots. Retry'),
              ),
            )
          : profile == null || profile.savedSpots.isEmpty
          ? const Center(child: Text('No saved places yet.'))
          : ListView(
              padding: const EdgeInsets.all(AppSpacing.medium),
              children: [
                Text(profile.name, style: AppTextStyles.appTitle),
                const SizedBox(height: AppSpacing.small),
                for (final place in profile.savedSpots)
                  Card(
                    margin: const EdgeInsets.only(bottom: AppSpacing.small),
                    child: ListTile(
                      onTap: () => _openPlace(context, place),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: SizedBox(
                          width: 56,
                          height: 56,
                          child: PlacePhoto(place: place),
                        ),
                      ),
                      title: Text(place.name, style: AppTextStyles.label),
                      subtitle: Text(place.area),
                      trailing: _heartButton(context, place),
                    ),
                  ),
              ],
            ),
    );
  }
}

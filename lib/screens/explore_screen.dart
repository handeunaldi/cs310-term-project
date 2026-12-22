import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/public_profile.dart';
import '../providers/explore_provider.dart';
import '../theme/app_spacing.dart';
import '../theme/text_styles.dart';
import '../widgets/app_bottom_nav.dart';
import '../widgets/saved_spots_grid.dart';
import 'profile_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _searchController = TextEditingController();
  bool _searching = false;

  String _searchKey(String text) {
    const letters = {
      'ç': 'c',
      'ğ': 'g',
      'ı': 'i',
      'ö': 'o',
      'ş': 's',
      'ü': 'u',
    };
    return text.trim().toLowerCase().replaceAllMapped(
      RegExp('[çğıöşü\u0307]'),
      (match) => letters[match[0]] ?? '',
    );
  }

  void _closeSearch() {
    FocusScope.of(context).unfocus();
    _searchController.clear();
    setState(() => _searching = false);
  }

  void _openProfile(PublicProfile profile) {
    FocusScope.of(context).unfocus();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(publicProfileId: profile.id),
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final query = _searchKey(_searchController.text)
        .replaceFirst(RegExp(r'^@'), '');
    final feed = context.watch<ExploreProvider>();
    final matches = feed.profiles.where((profile) {
      return _searchKey(profile.name).contains(query) ||
          _searchKey(profile.username).contains(query);
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.medium,
            AppSpacing.medium,
            AppSpacing.medium,
            0,
          ),
          child: Column(
            children: [
              TextField(
                controller: _searchController,
                onTap: () => setState(() => _searching = true),
                onChanged: (_) => setState(() => _searching = true),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search profile',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _searching
                      ? IconButton(
                          tooltip: 'Close search',
                          onPressed: _closeSearch,
                          icon: const Icon(Icons.close),
                        )
                      : null,
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSpacing.radius),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.medium),
              Expanded(
                child: _searching && feed.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _searching && feed.loadFailed
                    ? Center(
                        child: TextButton(
                          onPressed: feed.reload,
                          child: const Text('Could not load profiles. Retry'),
                        ),
                      )
                    : _searching
                    ? _ProfileResults(
                        profiles: matches,
                        onProfileTap: _openProfile,
                      )
                    : ListView(
                        children: [
                          Text(
                            "Where's the crew heading next?",
                            style: AppTextStyles.appTitle,
                          ),
                          const SizedBox(height: AppSpacing.medium),
                          Card(
                            color: Theme.of(context).cardColor,
                            margin: EdgeInsets.zero,
                            elevation: 0,
                            child: Padding(
                              padding: const EdgeInsets.all(AppSpacing.medium),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        const Text(
                                          'Plan with your crew',
                                          style: AppTextStyles.label,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Swipe together, decide together.',
                                          style: AppTextStyles.small.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: AppSpacing.small),
                                  FilledButton(
                                    onPressed: () =>
                                        Navigator.pushNamed(context, '/crews'),
                                    child: const Text('See crews'),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacing.large),
                          const Text(
                            'Saved by others',
                            style: AppTextStyles.label,
                          ),
                          const SizedBox(height: AppSpacing.small),
                          if (feed.isLoading)
                            const LinearProgressIndicator()
                          else if (feed.loadFailed)
                            TextButton(
                              onPressed: feed.reload,
                              child: const Text(
                                'Could not load saved spots. Retry',
                              ),
                            )
                          else
                            _SavedSpots(
                              profiles: feed.profiles,
                              onProfileTap: _openProfile,
                            ),
                          const SizedBox(height: AppSpacing.small),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const SafeArea(
        top: false,
        child: AppBottomNav(currentIndex: 0),
      ),
    );
  }
}

class _ProfileResults extends StatelessWidget {
  final List<PublicProfile> profiles;
  final ValueChanged<PublicProfile> onProfileTap;

  const _ProfileResults({required this.profiles, required this.onProfileTap});

  @override
  Widget build(BuildContext context) {
    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      children: [
        const Text('Profiles', style: AppTextStyles.label),
        const SizedBox(height: AppSpacing.small),
        if (profiles.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpacing.medium),
            child: Text('No profiles found.'),
          ),
        for (final profile in profiles)
          Card(
            margin: const EdgeInsets.only(bottom: AppSpacing.small),
            elevation: 0,
            color: Theme.of(context).cardColor,
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Color(profile.avatarColor),
                foregroundColor: Colors.white,
                child: Text(profile.initials),
              ),
              title: Text(profile.name, style: AppTextStyles.label),
              subtitle: Text(
                '@${profile.username}',
                style: AppTextStyles.small,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => onProfileTap(profile),
            ),
          ),
      ],
    );
  }
}

class _SavedSpots extends StatelessWidget {
  final List<PublicProfile> profiles;
  final ValueChanged<PublicProfile> onProfileTap;

  const _SavedSpots({required this.profiles, required this.onProfileTap});

  @override
  Widget build(BuildContext context) {
    final mostSavedSpots = profiles.fold<int>(
      0,
      (count, profile) =>
          profile.savedSpots.length > count ? profile.savedSpots.length : count,
    );
    final spots = [
      for (var index = 0; index < mostSavedSpots; index++)
        for (final profile in profiles)
          if (index < profile.savedSpots.length)
            (profile: profile, place: profile.savedSpots[index]),
    ];

    if (spots.isEmpty) {
      return const Text('No saved spots yet.');
    }

    return SavedSpotsGrid(
      itemCount: spots.length,
      itemBuilder: (index) {
        final entry = spots[index];
        return SavedSpotTile(
          profile: entry.profile,
          place: entry.place,
          onTap: () => onProfileTap(entry.profile),
        );
      },
    );
  }
}

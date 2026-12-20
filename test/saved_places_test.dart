import 'dart:async';

import 'package:cs310_project_step_2/models/place.dart';
import 'package:cs310_project_step_2/models/public_profile.dart';
import 'package:cs310_project_step_2/providers/saved_picks_provider.dart';
import 'package:cs310_project_step_2/services/saved_picks_repository.dart';
import 'package:cs310_project_step_2/widgets/saved_place_action.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

const cafe = Place(id: 'cafe', name: 'Cafe', area: '', rating: 0, review: '');
const park = Place(id: 'park', name: 'Park', area: '', rating: 0, review: '');

class MemoryPicksRepository implements SavedPicksRepository {
  List<Place> _places = const [];

  @override
  Future<List<Place>> load() async => _places;

  @override
  Future<void> save(List<Place> places) async {
    _places = places;
  }
}

void main() {
  test(
    'Loading or reloading a device list does not update the profile',
    () async {
      final repository = MemoryPicksRepository();
      var profileWrites = 0;
      final provider = SavedPicksProvider(
        repository,
        updatePublicPicks: (_, _) async => profileWrites++,
      );
      addTearDown(provider.dispose);
      await Future<void>.delayed(Duration.zero);
      expect(provider.places, isEmpty);

      await repository.save([cafe]);
      await provider.reload();

      expect(provider.places, [cafe]);
      expect(profileWrites, 0);
    },
  );

  test(
    'Public changes contain only the edited places and run in order',
    () async {
      final firstWrite = Completer<void>();
      final changes = <(List<Place>, String?)>[];
      final repository = MemoryPicksRepository();
      await repository.save([park]);
      final provider = SavedPicksProvider(
        repository,
        updatePublicPicks: (additions, removedId) async {
          changes.add((additions, removedId));
          if (changes.length == 1) await firstWrite.future;
        },
      );
      addTearDown(provider.dispose);
      await Future<void>.delayed(Duration.zero);

      await provider.addAll([cafe]);
      await provider.remove(cafe.id);

      expect(provider.places, [park]);
      expect(changes, hasLength(1));
      expect(changes.first.$1, [cafe]);
      expect(changes.first.$2, isNull);

      firstWrite.complete();
      await Future<void>.delayed(Duration.zero);
      expect(changes, hasLength(2));
      expect(changes.last.$1, isEmpty);
      expect(changes.last.$2, cafe.id);
    },
  );

  test('Explore can decode profiles containing malformed saved places', () {
    final broken = PublicProfile.fromJson('broken', {
      'name': false,
      'avatarColor': double.infinity,
      'visited': '2',
      'savedSpots': [
        10,
        <String, dynamic>{
          'id': 'spot',
          'area': 3,
          'rating': '4.5',
          'tags': ['quiet', null, true],
        },
        <String, dynamic>{'rating': 'NaN'},
      ],
    });
    final valid = PublicProfile.fromJson('valid', {
      'name': 'Valid profile',
      'savedSpots': [cafe.toJson()],
    });

    expect(broken.name, 'Unknown profile');
    expect(broken.avatarColor, 0xFF386557);
    expect(broken.visited, 0);
    expect(broken.savedSpots.map((place) => place.rating), [4.5, 0]);
    expect(broken.savedSpots.first.tags, ['quiet']);
    expect(valid.savedSpots.single.name, cafe.name);
  });

  testWidgets('The shared action saves and removes using the same provider', (
    tester,
  ) async {
    final provider = SavedPicksProvider(MemoryPicksRepository());
    addTearDown(provider.dispose);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: provider,
        child: MaterialApp(
          home: Scaffold(
            body: Consumer<SavedPicksProvider>(
              builder: (context, picks, _) => TextButton(
                onPressed: () => toggleSavedPlace(
                  context,
                  cafe,
                  saved: picks.places.contains(cafe),
                ),
                child: const Text('Toggle'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Toggle'));
    await tester.pumpAndSettle();
    expect(provider.places, [cafe]);
    expect(find.text('Cafe added to your profile.'), findsOneWidget);
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .removeCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Toggle'));
    await tester.pumpAndSettle();
    expect(provider.places, isEmpty);
    expect(find.text('Cafe removed from your profile.'), findsOneWidget);
  });
}

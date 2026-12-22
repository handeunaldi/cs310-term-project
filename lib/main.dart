import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'providers/crew_icon_provider.dart';
import 'providers/crew_provider.dart';
import 'providers/explore_provider.dart';
import 'providers/friends_provider.dart';
import 'providers/auth_provider.dart';
import 'providers/place_search_provider.dart';
import 'providers/saved_picks_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/crews_screen.dart';
import 'screens/explore_screen.dart';
import 'theme/app_theme.dart';
import 'screens/sign_up_screen.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/pick_spots_screen.dart';
import 'screens/your_picks_screen.dart';
import 'screens/profile_screen.dart';
import 'services/auth_service.dart';
import 'services/crew_icon_preferences.dart';
import 'services/crew_service.dart';
import 'services/explore_service.dart';
import 'services/firebase_setup.dart';
import 'services/friends_service.dart';
import 'services/last_search_preferences.dart';
import 'services/place_search_service.dart';
import 'services/saved_picks_repository.dart';
import 'services/theme_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final firebaseAuth = await initializeFirebaseAuth();
    final auth = AuthService(firebaseAuth);
    final firestore = initializeFirestore(firebaseAuth.app);
    final user = await auth.users.first;
    final themePreferences = ThemePreferences();
    final themeMode = await themePreferences.load();
    runApp(
      MultiProvider(
        providers: [
          Provider<AuthService>.value(value: auth),
          Provider<FirebaseFirestore>.value(value: firestore),
          ChangeNotifierProvider(create: (_) => AuthProvider(auth, user)),
          ChangeNotifierProvider(
            create: (_) => ThemeProvider(themePreferences, themeMode),
          ),
        ],
        child: const PlacesToGoApp(),
      ),
    );
  } catch (error) {
    debugPrint('Firebase startup failed: $error');
    runApp(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: Text('Firebase setup is required. See the README.'),
          ),
        ),
      ),
    );
  }
}

class PlacesToGoApp extends StatelessWidget {
  const PlacesToGoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final themeMode = context.select((ThemeProvider theme) => theme.mode);
    final app = MaterialApp(
      key: ValueKey(user?.uid),
      title: 'Places To Go',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      initialRoute: '/',
      home: user == null ? const LoginScreen() : const HomeScreen(),
      routes: {
        if (user == null) ...{
          '/login': (context) => const LoginScreen(),
          '/signup': (context) => const SignUpScreen(),
        } else ...{
          '/home': (context) => const HomeScreen(),
          '/spots': (context) => const PickSpotsScreen(),
          '/picks': (context) => const YourPicksScreen(),
          '/profile': (context) => const ProfileScreen(),
          '/explore': (context) => const ExploreScreen(),
          '/crews': (context) => const CrewsScreen(),
        },
      },
    );

    if (user == null) return app;
    final firestore = context.read<FirebaseFirestore>();
    final friendsService = FriendsService(
      firestore,
      user.uid,
      name: _profileName(user.displayName, user.email),
      username: _username(user.email, user.uid),
    );
    return MultiProvider(
      key: ValueKey(user.uid),
      providers: [
        ChangeNotifierProvider(
          lazy: false,
          create: (_) => SavedPicksProvider(
            SavedPicksRepository(user.uid),
            updatePublicPicks: friendsService.updateSavedSpots,
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => PlaceSearchProvider(
            PlaceSearchService(),
            LastSearchPreferences(user.uid),
          ),
        ),
        ChangeNotifierProvider(
          create: (_) => CrewProvider(CrewService(firestore, user.uid)),
        ),
        ChangeNotifierProvider(
          create: (_) => CrewIconProvider(CrewIconPreferences(user.uid)),
        ),
        ChangeNotifierProvider(
          create: (_) =>
              ExploreProvider(ExploreService(firestore), userId: user.uid),
        ),
        ChangeNotifierProvider(
          lazy: false,
          create: (_) => FriendsProvider(friendsService),
        ),
      ],
      child: app,
    );
  }
}

String _profileName(String? displayName, String? email) {
  final name = displayName?.trim() ?? '';
  if (name.isNotEmpty) return name;
  return email?.split('@').first ?? 'New user';
}

String _username(String? email, String uid) {
  final handle = email?.split('@').first.toLowerCase() ?? '';
  return handle.isEmpty ? uid.substring(0, 8) : handle;
}

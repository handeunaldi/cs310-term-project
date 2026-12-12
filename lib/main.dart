import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/crew_store.dart';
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
import 'services/firebase_setup.dart';
import 'services/last_search_preferences.dart';
import 'services/place_search_service.dart';
import 'services/saved_picks_repository.dart';
import 'services/theme_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final auth = AuthService(await initializeFirebaseAuth());
    final user = await auth.users.first;
    final themePreferences = ThemePreferences();
    final themeMode = await themePreferences.load();
    runApp(
      MultiProvider(
        providers: [
          Provider<AuthService>.value(value: auth),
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

class PlacesToGoApp extends StatefulWidget {
  const PlacesToGoApp({super.key});

  @override
  State<PlacesToGoApp> createState() => _PlacesToGoAppState();
}

class _PlacesToGoAppState extends State<PlacesToGoApp> {
  final _crewStore = CrewStore();

  @override
  void dispose() {
    _crewStore.dispose();
    super.dispose();
  }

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
          '/profile': (context) => ValueListenableBuilder(
            valueListenable: _crewStore,
            builder: (context, crews, child) => ProfileScreen(crews: crews),
          ),
          '/explore': (context) => const ExploreScreen(),
          '/crews': (context) => CrewsScreen(
            store: _crewStore,
            initialSpotCount:
                ModalRoute.of(context)?.settings.arguments as int?,
          ),
        },
      },
    );

    if (user == null) return app;
    return MultiProvider(
      key: ValueKey(user.uid),
      providers: [
        ChangeNotifierProvider(
          lazy: false,
          create: (_) => SavedPicksProvider(SavedPicksRepository(user.uid)),
        ),
        ChangeNotifierProvider(
          create: (_) => PlaceSearchProvider(
            PlaceSearchService(),
            LastSearchPreferences(user.uid),
          ),
        ),
      ],
      child: app,
    );
  }
}

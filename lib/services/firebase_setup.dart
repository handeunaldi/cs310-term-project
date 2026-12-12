import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';

Future<FirebaseAuth> initializeFirebaseAuth() async {
  const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  const appId = String.fromEnvironment('FIREBASE_APP_ID');
  const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  const authDomain = String.fromEnvironment('FIREBASE_AUTH_DOMAIN');
  const emulatorHost = String.fromEnvironment('FIREBASE_AUTH_EMULATOR_HOST');

  FirebaseOptions? options;
  if ([apiKey, appId, projectId, senderId].any((value) => value.isNotEmpty)) {
    if ([apiKey, appId, projectId, senderId].any((value) => value.isEmpty)) {
      throw StateError('Firebase client configuration is incomplete.');
    }
    options = FirebaseOptions(
      apiKey: apiKey,
      appId: appId,
      messagingSenderId: senderId,
      projectId: projectId,
      authDomain: authDomain.isEmpty ? null : authDomain,
    );
  }

  final app = await Firebase.initializeApp(
    options:
        options ??
        (emulatorHost.isEmpty ? DefaultFirebaseOptions.currentPlatform : null),
    demoProjectId: options == null && emulatorHost.isNotEmpty
        ? 'demo-places-to-go'
        : null,
  );
  final auth = FirebaseAuth.instanceFor(app: app);
  if (emulatorHost.isNotEmpty) {
    await auth.useAuthEmulator(emulatorHost, 9099);
  }
  return auth;
}

FirebaseFirestore initializeFirestore(FirebaseApp app) {
  const authEmulatorHost = String.fromEnvironment(
    'FIREBASE_AUTH_EMULATOR_HOST',
  );
  const host = String.fromEnvironment(
    'FIREBASE_FIRESTORE_EMULATOR_HOST',
    defaultValue: authEmulatorHost,
  );
  final firestore = FirebaseFirestore.instanceFor(app: app);
  if (host.isNotEmpty) {
    firestore.settings = const Settings(persistenceEnabled: false);
    firestore.useFirestoreEmulator(host, 8080);
  }
  return firestore;
}

// Firebase client configuration for the Android and iOS apps registered in
// the places-to-go-cs310 project.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'Firebase is not configured for the web. Run the app on Android or iOS.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'Firebase is not configured for $defaultTargetPlatform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAbC5aVbQjB7J4xbWdqH4-CRtiodmHszGo',
    appId: '1:734329375426:android:a690b2f51a1ad1d14c095b',
    messagingSenderId: '734329375426',
    projectId: 'places-to-go-cs310',
    storageBucket: 'places-to-go-cs310.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBIsT9H5RmGjLxzuA0oKh9hXAwo_dpsPCg',
    appId: '1:734329375426:ios:211aef7f5074f4824c095b',
    messagingSenderId: '734329375426',
    projectId: 'places-to-go-cs310',
    storageBucket: 'places-to-go-cs310.firebasestorage.app',
    iosBundleId: 'com.example.cs310ProjectStep2',
  );
}

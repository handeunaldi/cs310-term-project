import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(AuthService auth, this._user) {
    _subscription = auth.users.listen(
      (user) {
        _user = user;
        notifyListeners();
      },
      onError: (Object error) => debugPrint('Auth state update failed: $error'),
    );
  }

  late final StreamSubscription<User?> _subscription;
  User? _user;

  User? get user => _user;

  @override
  void dispose() {
    unawaited(_subscription.cancel());
    super.dispose();
  }
}

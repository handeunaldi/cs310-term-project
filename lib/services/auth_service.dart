import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  AuthService(this._auth);

  final FirebaseAuth _auth;

  Stream<User?> get users => _auth.userChanges();

  Future<void> signIn({required String email, required String password}) async {
    await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final credential = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await credential.user?.updateDisplayName(name.trim());
  }

  Future<void> signOut() => _auth.signOut();

  static String errorMessage(Object error) {
    return switch (error) {
      FirebaseAuthException(code: 'email-already-in-use') =>
        'An account already exists for this email.',
      FirebaseAuthException(code: 'weak-password') =>
        'Choose a stronger password.',
      FirebaseAuthException(code: 'invalid-email') => 'Enter a valid email.',
      FirebaseAuthException(
        code: 'invalid-credential' || 'wrong-password' || 'user-not-found',
      ) =>
        'The email or password is incorrect.',
      FirebaseAuthException(code: 'user-disabled') =>
        'This account has been disabled.',
      FirebaseAuthException(code: 'network-request-failed') =>
        'Check your internet connection and try again.',
      FirebaseAuthException(code: 'too-many-requests') =>
        'Too many attempts. Wait a moment and try again.',
      FirebaseAuthException(code: 'operation-not-allowed') =>
        'Email and password sign-in is unavailable.',
      _ => 'Could not complete the request. Please try again.',
    };
  }
}

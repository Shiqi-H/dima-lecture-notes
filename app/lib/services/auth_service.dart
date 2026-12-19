import 'package:firebase_auth/firebase_auth.dart';

/// Something went wrong while signing in. [message] can be shown to the user.
class AuthException implements Exception {
  const AuthException(this.message);

  final String message;
}

/// Accounts with email and password.
class AuthService {
  AuthService(this._auth);

  final FirebaseAuth _auth;

  /// Null when nobody is signed in.
  String? get userId => _auth.currentUser?.uid;

  Stream<String?> get userIdChanges =>
      _auth.authStateChanges().map((user) => user?.uid);

  Future<void> signIn(String email, String password) => _run(
    () => _auth.signInWithEmailAndPassword(email: email, password: password),
  );

  Future<void> register(String email, String password) => _run(
    () =>
        _auth.createUserWithEmailAndPassword(email: email, password: password),
  );

  Future<void> sendPasswordReset(String email) =>
      _run(() => _auth.sendPasswordResetEmail(email: email));

  Future<void> signOut() => _auth.signOut();

  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } on FirebaseAuthException catch (e) {
      throw AuthException(switch (e.code) {
        'invalid-email' => 'This email address is not valid',
        'email-already-in-use' => 'There is already an account with this email',
        'weak-password' => 'This password is too weak',
        'invalid-credential' ||
        'user-not-found' ||
        'wrong-password' => 'Wrong email or password',
        'network-request-failed' => 'No internet connection',
        'too-many-requests' => 'Too many attempts, try again later',
        _ => 'Something went wrong, try again',
      });
    }
  }
}

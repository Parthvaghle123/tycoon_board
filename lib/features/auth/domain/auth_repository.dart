import 'app_user.dart';

/// Methods throw `AuthFailure` or `AuthCancelled` when they do not succeed.
abstract interface class AuthRepository {
  Stream<AppUser?> authStateChanges();

  Future<void> signInWithGoogle();

  Future<void> signInAsGuest();

  Future<void> signOut();
}

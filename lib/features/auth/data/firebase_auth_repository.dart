import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/firebase/google_auth_config.dart';
import '../domain/app_user.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._googleSignIn);

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;
  Future<void>? _googleInitialization;

  @override
  Stream<AppUser?> authStateChanges() => _auth.authStateChanges().map(
    (user) => user == null
        ? null
        : AppUser(
            id: user.uid,
            isGuest: user.isAnonymous,
            displayName: user.displayName,
            email: user.email,
            photoUrl: user.photoURL,
          ),
  );

  @override
  Future<void> signInWithGoogle() => _guard(() async {
    await _initializeGoogle();
    final account = await _googleSignIn.authenticate();
    await _auth.signInWithCredential(
      GoogleAuthProvider.credential(idToken: account.authentication.idToken),
    );
  });

  @override
  Future<void> signInAsGuest() => _guard(_auth.signInAnonymously);

  @override
  Future<void> signOut() => _guard(() async {
    await _auth.signOut();
    // Also forget the Google account so the picker is shown next time.
    await _initializeGoogle();
    await _googleSignIn.signOut();
  });

  // GoogleSignIn must be initialized exactly once.
  Future<void> _initializeGoogle() => _googleInitialization ??= _googleSignIn
      .initialize(serverClientId: googleServerClientId);

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } on GoogleSignInException catch (e) {
      // Android also reports a missing SHA-1 as "canceled", so always log it.
      debugPrint('Google Sign-In failed: $e');
      throw switch (e.code) {
        GoogleSignInExceptionCode.canceled ||
        GoogleSignInExceptionCode.interrupted => const AuthCancelled(),
        GoogleSignInExceptionCode.clientConfigurationError ||
        GoogleSignInExceptionCode.providerConfigurationError =>
          const AuthFailure('Google Sign-In is not set up correctly yet.'),
        _ => const AuthFailure('Google Sign-In failed. Please try again.'),
      };
    } on FirebaseAuthException catch (e) {
      debugPrint('Firebase Auth failed: $e');
      throw AuthFailure(_messageFor(e.code));
    }
  }

  static String _messageFor(String code) => switch (code) {
    'account-exists-with-different-credential' =>
      'This email is already used with another sign-in method.',
    'user-disabled' => 'This account has been disabled.',
    'too-many-requests' => 'Too many attempts. Please try again later.',
    'network-request-failed' => 'No internet connection. Please try again.',
    'operation-not-allowed' ||
    'admin-restricted-operation' ||
    'configuration-not-found' =>
      'This sign-in method is not enabled in Firebase.',
    _ => 'Something went wrong. Please try again.',
  };
}

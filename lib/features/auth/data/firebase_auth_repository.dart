import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/firebase/google_auth_config.dart';
import '../domain/app_user.dart';
import '../domain/auth_failure.dart';
import '../domain/auth_repository.dart';
import 'user_records.dart';

class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository(this._auth, this._googleSignIn, this._records);

  final FirebaseAuth _auth;
  final GoogleSignIn _googleSignIn;
  final UserRecords _records;
  Future<void>? _googleInitialization;

  @override
  Stream<AppUser?> authStateChanges() => _auth.authStateChanges().map((user) {
    if (user == null) return null;
    // Runs after every login, whatever the method, and when the app starts.
    // So accounts from before there were records get one too.
    unawaited(_records.save(user));
    return AppUser(
      id: user.uid,
      isGuest: user.isAnonymous,
      displayName: user.displayName,
      email: user.email,
      photoUrl: user.photoURL,
    );
  });

  @override
  Future<void> signInWithGoogle() => _guard(() async {
    await _auth.signInWithCredential(await _askGoogleAccount());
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

  @override
  Future<void> deleteAccount() => _guard(() async {
    final user = _auth.currentUser;
    if (user == null) return;
    final isGuest = user.isAnonymous;

    // Only the user may delete their record, so it has to go first.
    await _records.delete(user);
    try {
      await _deleteLogin(user);
    } catch (_) {
      // The account stays, so it keeps its record.
      unawaited(_records.save(user));
      rethrow;
    }

    if (isGuest) return;
    // Also take back the app's access to the Google account.
    try {
      await _initializeGoogle();
      await _googleSignIn.disconnect();
    } on Exception catch (e) {
      // The account is already gone, so this is not worth an error.
      debugPrint('Google disconnect failed: $e');
    }
  });

  Future<void> _deleteLogin(User user) async {
    try {
      await user.delete();
    } on FirebaseAuthException catch (e) {
      // Firebase only deletes accounts that have signed in recently.
      if (e.code != 'requires-recent-login' || user.isAnonymous) rethrow;
      await user.reauthenticateWithCredential(await _askGoogleAccount());
      await user.delete();
    }
  }

  /// Lets the user pick their Google account.
  Future<AuthCredential> _askGoogleAccount() async {
    await _initializeGoogle();
    final account = await _googleSignIn.authenticate();
    return GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
    );
  }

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
    } on FirebaseException catch (e) {
      debugPrint('Firestore failed: $e');
      throw AuthFailure(_messageFor(e.code));
    }
  }

  static String _messageFor(String code) => switch (code) {
    'account-exists-with-different-credential' =>
      'This email is already used with another sign-in method.',
    'user-mismatch' => 'Please choose the account you are logged in with.',
    'requires-recent-login' => 'Please log in again and retry.',
    'user-disabled' => 'This account has been disabled.',
    'too-many-requests' => 'Too many attempts. Please try again later.',
    'network-request-failed' ||
    'unavailable' ||
    'deadline-exceeded' => 'No internet connection. Please try again.',
    'operation-not-allowed' ||
    'admin-restricted-operation' ||
    'configuration-not-found' =>
      'This sign-in method is not enabled in Firebase.',
    _ => 'Something went wrong. Please try again.',
  };
}

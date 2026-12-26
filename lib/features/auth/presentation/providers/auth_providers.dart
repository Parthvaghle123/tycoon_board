import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../data/firebase_auth_repository.dart';
import '../../data/user_records.dart';
import '../../domain/app_user.dart';
import '../../domain/auth_failure.dart';
import '../../domain/auth_repository.dart';

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => FirebaseAuthRepository(
    FirebaseAuth.instance,
    GoogleSignIn.instance,
    UserRecords(FirebaseFirestore.instance),
  ),
);

/// The signed-in user, or null when signed out.
final authStateProvider = StreamProvider<AppUser?>(
  (ref) => ref.watch(authRepositoryProvider).authStateChanges(),
);

enum AuthAction { google, guest, signOut, delete }

class AuthActionState {
  const AuthActionState({this.inProgress, this.message});

  /// The action currently running, if any.
  final AuthAction? inProgress;

  /// Feedback to show once, set when an action finishes.
  final String? message;

  bool get isBusy => inProgress != null;
}

final authControllerProvider =
    NotifierProvider.autoDispose<AuthController, AuthActionState>(
      AuthController.new,
    );

class AuthController extends Notifier<AuthActionState> {
  @override
  AuthActionState build() => const AuthActionState();

  Future<void> signInWithGoogle() =>
      _run(AuthAction.google, (repository) => repository.signInWithGoogle());

  Future<void> signInAsGuest() =>
      _run(AuthAction.guest, (repository) => repository.signInAsGuest());

  Future<void> signOut() =>
      _run(AuthAction.signOut, (repository) => repository.signOut());

  /// Returns whether the account is gone.
  Future<bool> deleteAccount() => _run(
    AuthAction.delete,
    (repository) => repository.deleteAccount(),
    successMessage: 'Your account has been deleted.',
  );

  /// Returns whether [body] succeeded.
  Future<bool> _run(
    AuthAction action,
    Future<void> Function(AuthRepository repository) body, {
    String? successMessage,
  }) async {
    if (state.isBusy) return false;
    state = AuthActionState(inProgress: action);

    String? message;
    var isDone = false;
    try {
      await body(ref.read(authRepositoryProvider));
      isDone = true;
      message = successMessage;
    } on AuthCancelled {
      // Nothing to tell the user.
    } on AuthFailure catch (failure) {
      message = failure.message;
    } catch (error, stackTrace) {
      debugPrint('Unexpected auth error: $error\n$stackTrace');
      message = 'Something went wrong. Please try again.';
    }

    // Signing in or out replaces the page, which may dispose this controller.
    if (ref.mounted) state = AuthActionState(message: message);
    return isDone;
  }
}

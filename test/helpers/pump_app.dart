import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tycoon_board/app/app.dart';
import 'package:tycoon_board/core/storage/shared_preferences_provider.dart';
import 'package:tycoon_board/features/auth/domain/app_user.dart';
import 'package:tycoon_board/features/auth/domain/auth_repository.dart';
import 'package:tycoon_board/features/auth/presentation/providers/auth_providers.dart';

class FakeAuthRepository implements AuthRepository {
  final _changes = StreamController<AppUser?>.broadcast();
  final calls = <String>[];

  /// Thrown by the next sign-in call when set.
  Exception? error;

  Future<void> _signIn(String call, AppUser user) async {
    calls.add(call);
    if (error case final error?) throw error;
    _changes.add(user);
  }

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield null;
    yield* _changes.stream;
  }

  @override
  Future<void> signInWithGoogle() => _signIn(
    'google',
    const AppUser(id: 'g', isGuest: false, displayName: 'Asha'),
  );

  @override
  Future<void> signInAsGuest() =>
      _signIn('guest', const AppUser(id: 'a', isGuest: true));

  @override
  Future<void> signOut() async => _changes.add(null);

  /// Completes the running [deleteAccount] when set.
  Completer<void>? deletion;

  @override
  Future<void> deleteAccount() async {
    calls.add('delete');
    await deletion?.future;
    if (error case final error?) throw error;
    _changes.add(null);
  }
}

Future<void> pumpApp(WidgetTester tester, {AuthRepository? auth}) async {
  final preferences = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(),
  );
  await tester.pumpWidget(
    ProviderScope(
      // A new key gives a fresh container, like restarting the app.
      key: UniqueKey(),
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        authRepositoryProvider.overrideWithValue(auth ?? FakeAuthRepository()),
      ],
      child: const TycoonBoardApp(),
    ),
  );
  await tester.pumpAndSettle();
}

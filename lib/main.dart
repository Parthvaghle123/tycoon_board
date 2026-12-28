import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'core/audio/button_sound.dart';
import 'core/firebase/firebase_initializer.dart';
import 'core/storage/shared_preferences_provider.dart';
import 'features/splash/presentation/pages/splash_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Loads behind the splash screen, so that it shows right away.
  late final SharedPreferencesWithCache preferences;
  Future<void> start() async {
    final (_, loaded) = await (
      initializeFirebase(),
      SharedPreferencesWithCache.create(
        cacheOptions: const SharedPreferencesWithCacheOptions(),
      ),
    ).wait;
    preferences = loaded;
  }

  final startUp = start();
  // Nothing waits for the sound.
  unawaited(ButtonSound.load());
  await SplashPage.precache();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWith((_) => preferences)],
      child: TycoonBoardApp(startUp: startUp),
    ),
  );
}

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/audio/game_sounds.dart';
import '../../../../core/storage/shared_preferences_provider.dart';

/// Whether buttons and the die make a sound. Saved on this phone.
final buttonSoundProvider = NotifierProvider<ButtonSoundNotifier, bool>(
  ButtonSoundNotifier.new,
);

class ButtonSoundNotifier extends Notifier<bool> {
  static const _key = 'button_sound';

  @override
  bool build() => GameSounds.isEnabled =
      ref.watch(sharedPreferencesProvider).getBool(_key) ?? true;

  void set({required bool isOn}) {
    state = GameSounds.isEnabled = isOn;
    unawaited(ref.read(sharedPreferencesProvider).setBool(_key, isOn));
  }
}

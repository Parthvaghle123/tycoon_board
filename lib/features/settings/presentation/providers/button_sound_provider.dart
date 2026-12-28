import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/audio/button_sound.dart';
import '../../../../core/storage/shared_preferences_provider.dart';

/// Whether buttons make a sound. Saved on this phone.
final buttonSoundProvider = NotifierProvider<ButtonSoundNotifier, bool>(
  ButtonSoundNotifier.new,
);

class ButtonSoundNotifier extends Notifier<bool> {
  static const _key = 'button_sound';

  @override
  bool build() => ButtonSound.isEnabled =
      ref.watch(sharedPreferencesProvider).getBool(_key) ?? true;

  void set({required bool isOn}) {
    state = ButtonSound.isEnabled = isOn;
    unawaited(ref.read(sharedPreferencesProvider).setBool(_key, isOn));
  }
}

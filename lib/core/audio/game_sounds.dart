import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../constants/app_assets.dart';

enum GameSound {
  /// Tapping any button.
  button(AppAssets.buttonSound),

  /// A step of a pawn.
  tap(AppAssets.tapSound),

  /// A player gets or pays money.
  coin(AppAssets.coinSound),

  /// Throwing the die. Its knocks fall on the bounces of the die's animation.
  dice(AppAssets.diceSound);

  const GameSound(this.asset);

  final String asset;
}

/// Plays the sounds of the game. Silent until [load] is done, and in tests.
abstract final class GameSounds {
  /// Whether the player wants to hear them.
  static bool isEnabled = true;

  /// Called instead of playing, in tests.
  @visibleForTesting
  static ValueChanged<GameSound>? debugOnPlay;

  /// Low latency first. Some phones refuse it and need the safer output.
  static const _outputs = [
    (lowLatency: true, bufferSize: 512),
    (lowLatency: false, bufferSize: 2048),
  ];

  static final _engine = SoLoud.instance;
  static final _sources = <GameSound, AudioSource>{};
  static AppLifecycleListener? _lifecycle;

  /// Starts the audio engine. The game goes on without sound if that fails.
  static Future<void> load() async {
    try {
      await _start();
      for (final sound in GameSound.values) {
        _sources[sound] = await _engine.loadAsset(sound.asset);
      }
      // The output takes a moment to wake up, which would delay the sound. So
      // it only sleeps while the app is in the background.
      _engine.setAudioDeviceIdleTimeout(null);
      _lifecycle ??= AppLifecycleListener(
        onShow: () => _engine.setAudioDeviceIdleTimeout(null),
        onHide: () =>
            _engine.setAudioDeviceIdleTimeout(const Duration(seconds: 1)),
      );
    } catch (error) {
      debugPrint('Game sounds: $error');
    }
  }

  static Future<void> _start() async {
    for (final output in _outputs) {
      try {
        return await _engine.init(
          lowLatency: output.lowLatency,
          bufferSize: output.bufferSize,
        );
      } catch (_) {
        if (output == _outputs.last) rethrow;
        _engine.deinit();
      }
    }
  }

  static void play(GameSound sound) {
    if (!isEnabled) return;
    debugOnPlay?.call(sound);
    final source = _sources[sound];
    if (source == null) return;
    try {
      _engine.play(source);
    } catch (error) {
      debugPrint('Game sounds: $error');
    }
  }

  /// Adds the button sound to what a button does. Null, for a disabled button, stays
  /// null.
  static VoidCallback? onTap(VoidCallback? action) => action == null
      ? null
      : () {
          // First, so that the switch for the sounds already counts.
          action();
          play(GameSound.button);
        };
}

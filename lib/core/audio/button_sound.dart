import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import '../constants/app_assets.dart';

/// The tap sound of every button. Silent until [load] is done, and in tests.
abstract final class ButtonSound {
  /// Whether the player wants to hear it.
  static bool isEnabled = true;

  /// Called instead of playing, in tests.
  @visibleForTesting
  static VoidCallback? debugOnPlay;

  /// Low latency first. Some phones refuse it and need the safer output.
  static const _outputs = [
    (lowLatency: true, bufferSize: 512),
    (lowLatency: false, bufferSize: 2048),
  ];

  static final _engine = SoLoud.instance;
  static AudioSource? _source;
  static AppLifecycleListener? _lifecycle;

  /// Starts the audio engine. The game goes on without sound if that fails.
  static Future<void> load() async {
    try {
      await _start();
      _source = await _engine.loadAsset(AppAssets.tapSound);
      // The output takes a moment to wake up, which would delay the sound. So
      // it only sleeps while the app is in the background.
      _engine.setAudioDeviceIdleTimeout(null);
      _lifecycle ??= AppLifecycleListener(
        onShow: () => _engine.setAudioDeviceIdleTimeout(null),
        onHide: () =>
            _engine.setAudioDeviceIdleTimeout(const Duration(seconds: 1)),
      );
    } catch (error) {
      debugPrint('Button sound: $error');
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

  static void play() {
    if (!isEnabled) return;
    debugOnPlay?.call();
    final source = _source;
    if (source == null) return;
    try {
      _engine.play(source);
    } catch (error) {
      debugPrint('Button sound: $error');
    }
  }

  /// Adds the sound to what a button does. Null, for a disabled button, stays
  /// null.
  static VoidCallback? on(VoidCallback? action) => action == null
      ? null
      : () {
          // First, so that the switch for this sound already counts.
          action();
          play();
        };
}

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:shared_preferences_platform_interface/types.dart';
import 'package:tycoon_board/core/audio/button_sound.dart';
import 'package:tycoon_board/features/auth/domain/auth_failure.dart';
import 'package:tycoon_board/features/auth/presentation/pages/login_page.dart';
import 'package:tycoon_board/features/home/presentation/pages/home_page.dart';
import 'package:tycoon_board/features/settings/presentation/pages/settings_page.dart';
import 'package:tycoon_board/features/settings/presentation/widgets/setting_switch.dart';

import '../../helpers/pump_app.dart';

const _stats = '{"played":3,"wins":1,"losses":2,"draws":0,"bestNetWorth":2000}';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({'onboarding_completed': true});
  });

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> openSettings(
    WidgetTester tester, {
    FakeAuthRepository? auth,
  }) async {
    await pumpApp(tester, auth: auth);
    await tapText(tester, 'Continue as Guest');
    await tapText(tester, 'Settings');
    expect(find.byType(SettingsPage), findsOneWidget);
  }

  testWidgets('every option can be switched', (tester) async {
    await openSettings(tester);
    for (final label in ['Background Music', 'Button Sound', 'Reminder']) {
      bool isOn() => tester
          .widget<SettingSwitch>(find.widgetWithText(SettingSwitch, label))
          .value;
      final before = isOn();
      await tapText(tester, label);
      expect(isOn(), !before);
    }
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(SettingsPage), findsNothing);
  });

  testWidgets('buttons sound until that is switched off, and it is saved', (
    tester,
  ) async {
    var sounds = 0;
    ButtonSound.debugOnPlay = () => sounds++;
    addTearDown(() {
      ButtonSound.debugOnPlay = null;
      ButtonSound.isEnabled = true;
    });
    await openSettings(tester);
    // The login button and the card on the home page.
    expect(sounds, 2);

    await tapText(tester, 'Button Sound');
    await tapText(tester, 'Reminder');
    expect(sounds, 2);

    // Restarting the app keeps it off.
    ButtonSound.isEnabled = true;
    await openSettings(tester);
    expect(sounds, 2);
    await tapText(tester, 'Button Sound');
    expect(sounds, 3);
  });

  testWidgets('asks before logging out', (tester) async {
    await openSettings(tester);
    await tapText(tester, 'Log Out');
    expect(find.textContaining('will be lost forever'), findsOneWidget);
    await tapText(tester, 'Stay');
    expect(find.byType(SettingsPage), findsOneWidget);

    await tapText(tester, 'Log Out');
    await tapText(tester, 'Yes, Log Out');
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(SettingsPage), findsNothing);
  });

  group('deleting the account', () {
    late FakeAuthRepository auth;
    setUp(() {
      auth = FakeAuthRepository();
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData({
            'onboarding_completed': true,
            'game_stats_a': _stats,
            'game_stats_g': _stats,
          });
    });
    Future<Set<String>> savedKeys() =>
        SharedPreferencesAsyncPlatform.instance!.getKeys(
          const GetPreferencesParameters(filter: PreferencesFilters()),
          const SharedPreferencesOptions(),
        );

    testWidgets('asks first', (tester) async {
      await openSettings(tester, auth: auth);
      await tapText(tester, 'Delete Account');
      expect(find.textContaining('cannot be undone'), findsOneWidget);
      await tapText(tester, 'Keep Account');
      expect(find.byType(SettingsPage), findsOneWidget);
      expect(auth.calls, isNot(contains('delete')));
    });

    testWidgets('removes its stats and returns to login', (tester) async {
      await openSettings(tester, auth: auth);
      await tapText(tester, 'Delete Account');
      auth.deletion = Completer();
      await tester.tap(find.text('Yes, Delete'));
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
      }
      // Nothing can be tapped meanwhile.
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('Quick Play').hitTestable(), findsNothing);

      auth.deletion!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(LoginPage), findsOneWidget);
      expect(find.byType(HomePage), findsNothing);
      expect(find.text('Your account has been deleted.'), findsOneWidget);
      // Other accounts on this phone keep theirs.
      expect(await savedKeys(), {'onboarding_completed', 'game_stats_g'});
    });

    for (final (error, message) in [
      (const AuthFailure('No internet'), 'No internet'),
      (const AuthCancelled(), null),
    ]) {
      testWidgets('keeps everything after $error', (tester) async {
        await openSettings(tester, auth: auth);
        auth.error = error;
        await tapText(tester, 'Delete Account');
        await tapText(tester, 'Yes, Delete');
        expect(find.byType(HomePage), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(
          find.byType(SnackBar),
          message == null ? findsNothing : findsOneWidget,
        );
        if (message != null) expect(find.text(message), findsOneWidget);
        expect(await savedKeys(), contains('game_stats_a'));
      });
    }
  });

  for (final size in const [Size(320, 568), Size(844, 390), Size(1024, 1366)]) {
    testWidgets('lays out without overflow at $size', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await openSettings(tester);
      await tapText(tester, 'Log Out');
      expect(find.text('Stay'), findsOneWidget);
    });
  }
}

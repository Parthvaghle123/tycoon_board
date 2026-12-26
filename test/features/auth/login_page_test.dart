import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:tycoon_board/features/auth/domain/auth_failure.dart';
import 'package:tycoon_board/features/auth/presentation/pages/login_page.dart';
import 'package:tycoon_board/features/home/presentation/pages/home_page.dart';

import '../../helpers/pump_app.dart';

void main() {
  late FakeAuthRepository auth;

  setUp(() {
    auth = FakeAuthRepository();
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.withData({'onboarding_completed': true});
  });

  Future<void> tap(WidgetTester tester, String label) async {
    await tester.ensureVisible(find.text(label));
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  testWidgets('Google sign-in opens home and sign out returns', (tester) async {
    await pumpApp(tester, auth: auth);
    await tap(tester, 'Continue with Google');
    expect(find.text('Asha'), findsOneWidget);

    await tap(tester, 'Settings');
    await tap(tester, 'Log Out');
    await tap(tester, 'Yes, Log Out');
    expect(find.byType(LoginPage), findsOneWidget);
    expect(find.byType(HomePage), findsNothing);
  });

  testWidgets('guest sign-in opens home', (tester) async {
    await pumpApp(tester, auth: auth);
    await tap(tester, 'Continue as Guest');
    expect(find.text('Guest'), findsOneWidget);
  });

  testWidgets('shows failures and stays silent on cancel', (tester) async {
    await pumpApp(tester, auth: auth);
    auth.error = const AuthCancelled();
    await tap(tester, 'Continue with Google');
    expect(find.byType(SnackBar), findsNothing);

    auth.error = const AuthFailure('No internet');
    await tap(tester, 'Continue as Guest');
    expect(find.text('No internet'), findsOneWidget);
    expect(find.byType(LoginPage), findsOneWidget);
  });

  for (final size in const [Size(320, 568), Size(844, 390), Size(1024, 1366)]) {
    testWidgets('lays out without overflow at $size', (tester) async {
      tester.view
        ..physicalSize = size
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(tester, auth: auth);
      expect(find.byType(LoginPage), findsOneWidget);
    });
  }
}

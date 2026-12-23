// Email and password sign-in screen (issue #15), on a fake Sure server.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';
import '../support/fake_sure.dart';
import '../support/memory_secret_store.dart';

Finder field(String label) => find.widgetWithText(TextField, label);

/// First run with the address already added, standing on the key screen.
Future<AppHarness> onKeyScreen(WidgetTester tester) async {
  final harness = AppHarness();
  await harness.start(tester);
  await harness.controller.addAddress('https://sure.example.ts.net');
  await tester.pumpAndSettle();
  await tester.tap(find.text('Continue'));
  await tester.pumpAndSettle();
  expect(find.text('How to get a key'), findsOneWidget);
  return harness;
}

Future<void> openSignIn(WidgetTester tester) async {
  await tester.tap(find.text('Sign in with email and password instead'));
  await tester.pumpAndSettle();
}

Future<void> fillAndSignIn(
  WidgetTester tester,
  AppHarness harness, {
  String? password,
}) async {
  await tester.enterText(field('Email'), harness.sure.loginEmail);
  await tester.enterText(
    field('Password'),
    password ?? harness.sure.loginPassword,
  );
  await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
  await tester.pumpAndSettle();
}

void main() {
  group('the way in', () {
    testWidgets(
      'the key screen offers it; the API key stays the first choice',
      (tester) async {
        await onKeyScreen(tester);
        expect(find.text('How to get a key'), findsOneWidget);
        expect(find.widgetWithText(FilledButton, 'Connect'), findsOneWidget);
        expect(
          find.text('Sign in with email and password instead'),
          findsOneWidget,
        );
      },
    );

    testWidgets('the warning about revoking comes before anything is typed', (
      tester,
    ) async {
      await onKeyScreen(tester);
      await openSignIn(tester);
      expect(find.text('An API key is the safer way'), findsOneWidget);
      expect(
        find.textContaining('cannot be switched off for one phone'),
        findsOneWidget,
      );
      expect(
        find.textContaining('deactivate your whole Sure user'),
        findsOneWidget,
      );
      expect(
        find.textContaining('does not store your email or password'),
        findsOneWidget,
      );
    });
  });

  group('signing in', () {
    testWidgets('email and password: connected, family shown, nothing kept', (
      tester,
    ) async {
      final harness = await onKeyScreen(tester);
      await openSignIn(tester);
      await fillAndSignIn(tester, harness);

      expect(find.textContaining('Online · '), findsOneWidget);
      await openStatusCard(tester);
      expect(find.text('Family: Test Family'), findsOneWidget);
      expect(harness.store.values['api_key'], startsWith('login-token:'));
      expect(
        harness.store.values.values.join(),
        isNot(contains('correct horse')),
      );
    });

    testWidgets('the password is hidden until asked', (tester) async {
      await onKeyScreen(tester);
      await openSignIn(tester);
      bool hidden() => tester.widget<TextField>(field('Password')).obscureText;
      expect(hidden(), isTrue);
      await tester.tap(find.byTooltip('Show password'));
      await tester.pump();
      expect(hidden(), isFalse);
    });

    testWidgets('a wrong password says so and saves nothing', (tester) async {
      final harness = await onKeyScreen(tester);
      await openSignIn(tester);
      await fillAndSignIn(tester, harness, password: 'wrong');
      expect(
        find.textContaining('does not accept this email and password'),
        findsOneWidget,
      );
      expect(harness.store.values.containsKey('api_key'), isFalse);
    });

    testWidgets('a server without password logins points to the API key', (
      tester,
    ) async {
      final harness = await onKeyScreen(tester);
      harness.sure.localLoginDisabled = true;
      await openSignIn(tester);
      await fillAndSignIn(tester, harness);
      expect(
        find.textContaining('does not allow email and password logins'),
        findsOneWidget,
      );
    });

    testWidgets('offline: explained, nothing saved', (tester) async {
      final harness = await onKeyScreen(tester);
      harness.sure.upHosts.clear();
      await openSignIn(tester);
      await fillAndSignIn(tester, harness);
      expect(find.textContaining('not reachable right now'), findsOneWidget);
      expect(harness.store.values.containsKey('api_key'), isFalse);
    });

    testWidgets('empty fields: asked to fill them, no request', (tester) async {
      final harness = await onKeyScreen(tester);
      await openSignIn(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(find.text('Enter your email and your password.'), findsOneWidget);
      expect(harness.sure.loginBodies, isEmpty);
    });
  });

  group('two-factor code', () {
    testWidgets('the second step asks for the code, then connects', (
      tester,
    ) async {
      final harness = await onKeyScreen(tester);
      harness.sure.mfaCode = '123456';
      await openSignIn(tester);
      await fillAndSignIn(tester, harness);

      expect(find.text('Second step'), findsOneWidget);
      expect(find.textContaining('current 6-digit code'), findsOneWidget);
      expect(harness.store.values.containsKey('api_key'), isFalse);

      await tester.enterText(field('Code'), '123456');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Online · '), findsOneWidget);
      expect(harness.store.values['api_key'], startsWith('login-token:'));
    });

    testWidgets('a wrong code is explained and can be retyped', (tester) async {
      final harness = await onKeyScreen(tester);
      harness.sure.mfaCode = '123456';
      await openSignIn(tester);
      await fillAndSignIn(tester, harness);

      await tester.enterText(field('Code'), '000000');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(find.textContaining('does not accept this code'), findsOneWidget);
      expect(harness.store.values.containsKey('api_key'), isFalse);

      await tester.enterText(field('Code'), '123456');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Online · '), findsOneWidget);
    });

    testWidgets('"Change email or password" goes back to the first step', (
      tester,
    ) async {
      final harness = await onKeyScreen(tester);
      harness.sure.mfaCode = '123456';
      await openSignIn(tester);
      await fillAndSignIn(tester, harness);
      await tester.tap(find.text('Change email or password'));
      await tester.pumpAndSettle();
      expect(find.text('Second step'), findsNothing);
      expect(tester.widget<TextField>(field('Email')).enabled, isTrue);
    });
  });

  group('a different family', () {
    testWidgets('asks first; "Continue anyway" completes without a new code', (
      tester,
    ) async {
      // An owner who already uses an API key, and then moves to another server.
      final harness = AppHarness(store: MemorySecretStore(setUpStorage()));
      await harness.start(tester);
      harness.sure.family = 'ffffffff-0000-0000-0000-000000000001';
      harness.sure.mfaCode = '123456';

      // Back on the settings route: "Replace key" -> key screen -> sign in.
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Server and key'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Replace key'));
      await tester.pumpAndSettle();
      await openSignIn(tester);
      await fillAndSignIn(tester, harness);
      await tester.enterText(field('Code'), '123456');
      await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
      // The button's spinner keeps animating under the dialog, so the screen
      // never "settles": pump a little instead.
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }

      expect(find.text('A different Sure family'), findsOneWidget);
      expect(
        find.textContaining('This login belongs to a different Sure family'),
        findsOneWidget,
      );
      final logins = harness.sure.loginBodies.length;
      await tester.tap(find.text('Continue anyway'));
      await tester.pumpAndSettle();
      expect(harness.sure.loginBodies.length, logins);
      expect(harness.store.values['api_key'], startsWith('login-token:'));
    });
  });

  group('"Server and key" shows which way is used', () {
    Future<AppHarness> apiKeyApp(WidgetTester tester) async {
      final harness = AppHarness(store: MemorySecretStore(setUpStorage()));
      await harness.start(tester);
      return harness;
    }

    Future<void> openServerAndKey(
      WidgetTester tester, {
      bool login = false,
    }) async {
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.text(login ? 'Server and login' : 'Server and key'),
      );
      await tester.pumpAndSettle();
    }

    /// From "Server and key" with an API key: replace it by a login.
    Future<void> switchToLogin(WidgetTester tester, AppHarness harness) async {
      await tester.tap(find.text('Replace key'));
      await tester.pumpAndSettle();
      await openSignIn(tester);
      await fillAndSignIn(tester, harness);
    }

    testWidgets('an API key: key actions only', (tester) async {
      await apiKeyApp(tester);
      await openServerAndKey(tester);
      expect(find.text('A key is stored on this phone.'), findsOneWidget);
      expect(find.text('Replace key'), findsOneWidget);
      expect(find.text('Remove key'), findsOneWidget);
      expect(find.text('Refresh login'), findsNothing);
      expect(find.text('Sign out'), findsNothing);
      expect(find.text('Email and password login'), findsNothing);
    });

    testWidgets('a login: says so, and offers refresh, sign in again, '
        'API key and sign out', (tester) async {
      final harness = await apiKeyApp(tester);
      await openServerAndKey(tester);
      await switchToLogin(tester, harness);

      expect(find.text('Email and password login'), findsOneWidget);
      expect(
        find.textContaining('signed in with email and password'),
        findsOneWidget,
      );
      expect(
        find.textContaining('cannot end this login for one phone'),
        findsOneWidget,
      );
      expect(find.text('Refresh login'), findsOneWidget);
      expect(find.text('Sign in again'), findsOneWidget);
      expect(find.text('Use an API key instead'), findsOneWidget);
      expect(find.text('Sign out'), findsOneWidget);
      expect(find.text('Replace key'), findsNothing);
      expect(find.text('Remove key'), findsNothing);
    });

    testWidgets('"Refresh login" gets a new pair and stores it', (
      tester,
    ) async {
      final harness = await apiKeyApp(tester);
      await openServerAndKey(tester);
      await switchToLogin(tester, harness);
      final before = harness.store.values['api_key'];

      await tester.tap(find.text('Refresh login'));
      await tester.pumpAndSettle();

      expect(find.text('Login renewed.'), findsOneWidget);
      expect(harness.sure.refreshBodies, hasLength(1));
      expect(harness.store.values['api_key'], isNot(before));
      expect(harness.store.values['api_key'], startsWith('login-token:'));
      expect(
        harness.store.values['login_refresh_token'],
        harness.sure.lastRefreshToken,
      );
    });

    testWidgets(
      'a login the server ended: told to sign in again, nothing deleted',
      (tester) async {
        final harness = await apiKeyApp(tester);
        await openServerAndKey(tester);
        await switchToLogin(tester, harness);
        harness.sure.validRefreshTokens.clear();

        await tester.tap(find.text('Refresh login'));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('no longer accepts this login'),
          findsOneWidget,
        );
        expect(harness.store.values['api_key'], startsWith('login-token:'));
        expect(harness.store.values['login_refresh_token'], isNotNull);
      },
    );

    testWidgets('"Refresh login" offline: says so, changes nothing', (
      tester,
    ) async {
      final harness = await apiKeyApp(tester);
      await openServerAndKey(tester);
      await switchToLogin(tester, harness);
      final before = Map.of(harness.store.values);
      harness.sure.upHosts.clear();

      await tester.tap(find.text('Refresh login'));
      await tester.pumpAndSettle();

      expect(find.textContaining('not reachable right now'), findsOneWidget);
      expect(harness.store.values, before);
    });

    testWidgets(
      '"Sign out" asks first, removes the tokens, keeps the addresses',
      (tester) async {
        final harness = await apiKeyApp(tester);
        await openServerAndKey(tester);
        await switchToLogin(tester, harness);

        await tester.tap(find.text('Sign out'));
        await tester.pumpAndSettle();
        expect(find.text('Sign out on this phone?'), findsOneWidget);
        expect(
          find.textContaining('stays valid on the server'),
          findsOneWidget,
        );
        await tester.tap(find.widgetWithText(TextButton, 'Cancel'));
        await tester.pumpAndSettle();
        expect(harness.store.values['api_key'], startsWith('login-token:'));

        await tester.tap(find.text('Sign out'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Sign out'));
        await tester.pumpAndSettle();

        expect(harness.store.values.containsKey('api_key'), isFalse);
        expect(
          harness.store.values.containsKey('login_refresh_token'),
          isFalse,
        );
        expect(find.text('Connect to Sure'), findsOneWidget);
        expect(harness.controller.settings.addresses, isNotEmpty);
      },
    );

    testWidgets('a restart still knows it is a login', (tester) async {
      final harness = await apiKeyApp(tester);
      await openServerAndKey(tester);
      await switchToLogin(tester, harness);

      await harness.start(tester);
      await openServerAndKey(tester, login: true);
      expect(find.text('Email and password login'), findsOneWidget);
      expect(find.text('Refresh login'), findsOneWidget);
    });

    testWidgets('"Use an API key instead" replaces the login by a key', (
      tester,
    ) async {
      final harness = await apiKeyApp(tester);
      await openServerAndKey(tester);
      await switchToLogin(tester, harness);

      await tester.tap(find.text('Use an API key instead'));
      await tester.pumpAndSettle();
      await tester.enterText(field('API key'), testKey);
      await tester.tap(find.widgetWithText(FilledButton, 'Connect'));
      await tester.pumpAndSettle();

      expect(harness.store.values['api_key'], testKey);
      expect(harness.store.values.containsKey('login_refresh_token'), isFalse);
      expect(find.text('Replace key'), findsOneWidget);
    });
  });
}

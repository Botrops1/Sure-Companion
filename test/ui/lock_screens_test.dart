// M9 phone test steps 1 to 3 (the app lock), as widget tests with a fake unlock
// prompt. What the real fingerprint prompt and the blank recent-apps card look
// like can only be seen on the phone.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/lock_grace.dart';
import 'package:sure_companion/security/app_authenticator.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';
import '../support/memory_secret_store.dart';

/// The steps Android really goes through (Flutter rejects shortcuts).
Future<void> goAway(WidgetTester tester) async {
  for (final state in const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pump();
}

Future<void> comeBack(WidgetTester tester) async {
  for (final state in const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    tester.binding.handleAppLifecycleStateChanged(state);
  }
  await tester.pumpAndSettle();
}

/// The app goes to the background and comes back (the calculator trip).
Future<void> backgroundAndBack(WidgetTester tester) async {
  await goAway(tester);
  await comeBack(tester);
}

Future<void> turnLockOn(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Settings'));
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(SwitchListTile, 'App lock'));
  await tester.pumpAndSettle();
}

void main() {
  group('step 1: turn the lock on, switch apps, come back', () {
    testWidgets('the switch asks once, then every return asks again', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      final auth = harness.env.authenticator;

      await turnLockOn(tester);
      expect(auth.prompts, 1, reason: 'proof that the prompt works');
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'App lock'),
            )
            .value,
        isTrue,
      );
      expect(harness.env.screenPrivacy.secure, isTrue);

      // Back on the home screen, then away and back: asked again.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await backgroundAndBack(tester);
      expect(auth.prompts, 2);
      expect(find.text('Test Wallet'), findsOneWidget, reason: 'unlocked');
    });

    testWidgets('while it is locked nothing of the app can be seen or read', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      final semantics = tester.ensureSemantics();
      await turnLockOn(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Test Wallet'), findsOneWidget);
      // The finder works: before the lock, the screen reader can see it.
      expect(find.bySemanticsLabel(RegExp('Test Wallet')), findsWidgets);

      harness.env.authenticator.answers.add(AuthOutcome.failed);
      await backgroundAndBack(tester);

      expect(find.text('Sure Companion is locked'), findsOneWidget);
      expect(find.text('That did not work. Try again.'), findsOneWidget);
      expect(find.text('Test Wallet'), findsNothing);
      expect(find.byTooltip('New entry'), findsNothing);
      // The screen reader sees the lock screen and nothing of the app.
      expect(
        find.bySemanticsLabel(RegExp('Test Wallet')),
        findsNothing,
        reason: 'hidden from the screen reader too',
      );
      expect(find.bySemanticsLabel('Sure Companion is locked'), findsOneWidget);

      await tester.tap(find.widgetWithText(FilledButton, 'Unlock'));
      await tester.pumpAndSettle();
      expect(find.text('Sure Companion is locked'), findsNothing);
      expect(find.text('Test Wallet'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a screen that was open is hidden too, and kept for later', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      await turnLockOn(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();

      await openForm(tester);
      await typeAmount(tester, '12,50');
      harness.env.authenticator.answers.add(AuthOutcome.failed);
      await backgroundAndBack(tester);
      expect(find.text('Sure Companion is locked'), findsOneWidget);
      expect(find.text('Amount'), findsNothing, reason: 'the form is hidden');

      await tester.tap(find.widgetWithText(FilledButton, 'Unlock'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<TextField>(find.widgetWithText(TextField, 'Amount'))
            .controller!
            .text,
        '12,50',
        reason: 'the half-typed entry is still there',
      );
    });

    testWidgets('with the lock off, coming back asks nothing', (tester) async {
      final harness = await startedApp(tester);
      await backgroundAndBack(tester);
      expect(harness.env.authenticator.prompts, 0);
      expect(find.text('Test Wallet'), findsOneWidget);
    });

    testWidgets('the lock can be switched off again', (tester) async {
      final harness = await startedApp(tester);
      await turnLockOn(tester);
      await tester.tap(find.widgetWithText(SwitchListTile, 'App lock'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'App lock'),
            )
            .value,
        isFalse,
      );
      expect(harness.env.screenPrivacy.secure, isFalse);
      expect(await harness.env.preferences.appLockEnabled(), isFalse);
    });
  });

  group('issue #16: grace period', () {
    testWidgets('the choice appears only while the lock is on', (tester) async {
      await startedApp(tester);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Ask again'), findsNothing);

      await tester.tap(find.widgetWithText(SwitchListTile, 'App lock'));
      await tester.pumpAndSettle();
      expect(find.text('Ask again'), findsOneWidget);
      expect(find.textContaining('Every time the app opens'), findsOneWidget);
    });

    testWidgets('after 1 minute: a short trip asks nothing, a long one asks', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      final auth = harness.env.authenticator;
      await turnLockOn(tester);
      await tester.tap(find.text('Ask again'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('After 1 minute away'));
      await tester.pumpAndSettle();
      expect(find.textContaining('After 1 minute away'), findsOneWidget);
      expect(await harness.env.preferences.appLockGrace(), LockGrace.oneMinute);
      await tester.pageBack();
      await tester.pumpAndSettle();
      auth.prompts = 0;

      await goAway(tester);
      harness.env.bootClock.advance(const Duration(seconds: 30));
      await comeBack(tester);
      expect(auth.prompts, 0);
      expect(find.text('Test Wallet'), findsOneWidget);

      await goAway(tester);
      harness.env.bootClock.advance(const Duration(minutes: 2));
      await comeBack(tester);
      expect(auth.prompts, 1);
      expect(find.text('Test Wallet'), findsOneWidget);
    });

    testWidgets(
      'a clock that cannot be read means the app asks, grace period or not',
      (tester) async {
        final harness = await startedApp(tester);
        await harness.env.preferences.setAppLockGrace(LockGrace.fiveMinutes);
        await turnLockOn(tester);
        await tester.pageBack();
        await tester.pumpAndSettle();
        // A restart reads the stored grace period.
        await harness.start(tester);
        harness.env.authenticator.prompts = 0;

        harness.env.bootClock.now = null;
        harness.env.authenticator.answers.add(AuthOutcome.failed);
        await backgroundAndBack(tester);
        expect(find.text('Sure Companion is locked'), findsOneWidget);
        expect(find.text('Test Wallet'), findsNothing);
      },
    );
  });

  group('step 2: cold start', () {
    testWidgets('asks before showing anything; wrong first try, then right', (
      tester,
    ) async {
      final harness = AppHarness(
        sure: serverWithAccountsAndCategories(),
        store: MemorySecretStore(setUpStorage()),
      );
      await harness.env.preferences.setAppLockEnabled(true);
      harness.env.authenticator.answers.add(AuthOutcome.failed);
      await harness.start(tester);
      await harness.env.accounts.setSelected('a1', true);
      await tester.pumpAndSettle();

      expect(harness.env.authenticator.prompts, 1);
      expect(find.text('Sure Companion is locked'), findsOneWidget);
      expect(find.text('Test Wallet'), findsNothing);
      expect(harness.env.screenPrivacy.secure, isTrue);

      await tester.tap(find.widgetWithText(FilledButton, 'Unlock'));
      await tester.pumpAndSettle();
      expect(find.text('Test Wallet'), findsOneWidget);
    });

    testWidgets('a restart keeps the lock on (it is stored)', (tester) async {
      final harness = await startedApp(tester);
      await turnLockOn(tester);
      final auth = harness.env.authenticator;
      auth.prompts = 0;

      // A new process on the same database.
      await harness.start(tester);
      expect(auth.prompts, 1);
      expect(harness.env.screenPrivacy.secure, isTrue);
    });
  });

  group('settings: phones that cannot do it', () {
    testWidgets('no screen lock set: says so, the switch stays off', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      harness.env.authenticator.supported = false;
      await turnLockOn(tester);

      expect(find.textContaining('no screen lock'), findsWidgets);
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'App lock'),
            )
            .value,
        isFalse,
      );
      expect(await harness.env.preferences.appLockEnabled(), isFalse);
      expect(harness.env.screenPrivacy.secure, isFalse);
    });

    testWidgets('unlocking failed while switching on: stays off, says why', (
      tester,
    ) async {
      final harness = await startedApp(tester);
      harness.env.authenticator.answers.add(AuthOutcome.failed);
      await turnLockOn(tester);

      expect(find.textContaining('unlocking did not work'), findsOneWidget);
      expect(
        tester
            .widget<SwitchListTile>(
              find.widgetWithText(SwitchListTile, 'App lock'),
            )
            .value,
        isFalse,
      );
    });

    testWidgets(
      'the lock is on but the phone lost its screen lock: opens, warns',
      (tester) async {
        final harness = AppHarness(
          sure: serverWithAccountsAndCategories(),
          store: MemorySecretStore(setUpStorage()),
        );
        await harness.env.preferences.setAppLockEnabled(true);
        harness.env.authenticator.supported = false;
        await harness.start(tester);

        expect(find.text('Sure Companion is locked'), findsNothing);
        await tester.tap(find.byTooltip('Settings'));
        await tester.pumpAndSettle();
        expect(find.textContaining('opened without asking'), findsOneWidget);
      },
    );
  });
}

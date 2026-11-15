import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';
import '../support/fake_sure.dart';
import '../support/memory_secret_store.dart';

Finder field(String label) => find.widgetWithText(TextField, label);

Future<void> typeAndTap(
  WidgetTester tester,
  String label,
  String text,
  String button,
) async {
  await tester.enterText(field(label), text);
  await tester.tap(find.widgetWithText(FilledButton, button));
  await tester.pumpAndSettle();
}

void main() {
  group('first run: addresses, then key', () {
    testWidgets('full walk: add, test, continue, paste key, see family', (
      tester,
    ) async {
      final harness = AppHarness();
      await harness.start(tester);

      expect(find.text('Connect to Sure'), findsOneWidget);
      // Nothing to continue with yet.
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
            .onPressed,
        isNull,
      );

      await typeAndTap(
        tester,
        'Server address',
        'https://sure.example.ts.net',
        'Add',
      );
      expect(find.text('1.  https://sure.example.ts.net'), findsOneWidget);
      expect(find.text('Tailscale address'), findsOneWidget);

      await tester.tap(find.text('Test'));
      await tester.pumpAndSettle();
      expect(find.text('Reachable ✓'), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('How to get a key'), findsOneWidget);

      await typeAndTap(tester, 'API key', testKey, 'Connect');

      // Home: online (M1 test step 2). The family name is on the status card,
      // which opens with a tap on that line.
      expect(find.textContaining('Online, updated'), findsOneWidget);
      await openStatusCard(tester);
      expect(find.text('Family: Test Family'), findsOneWidget);
      expect(find.text('Using your Tailscale address'), findsOneWidget);
      expect(harness.store.values['api_key'], testKey);
    });

    testWidgets('an unreachable address says so', (tester) async {
      await AppHarness().start(tester);
      await typeAndTap(
        tester,
        'Server address',
        'https://down.example.org',
        'Add',
      );
      await tester.tap(find.text('Test'));
      await tester.pumpAndSettle();
      expect(find.text('Not reachable from here right now'), findsOneWidget);
    });

    testWidgets('http with a public address is refused (M1 step 6)', (
      tester,
    ) async {
      final harness = AppHarness();
      await harness.start(tester);
      await typeAndTap(
        tester,
        'Server address',
        'http://finance.example.org',
        'Add',
      );
      expect(
        find.textContaining('only possible for home-network addresses'),
        findsOneWidget,
      );
      expect(harness.controller.settings.addresses, isEmpty);

      // Even with the opt-in on.
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await typeAndTap(
        tester,
        'Server address',
        'http://finance.example.org',
        'Add',
      );
      expect(
        find.textContaining('only possible for home-network addresses'),
        findsOneWidget,
      );
      expect(harness.controller.settings.addresses, isEmpty);
    });

    testWidgets('a home-network http address needs the switch first', (
      tester,
    ) async {
      final harness = AppHarness();
      await harness.start(tester);

      await typeAndTap(
        tester,
        'Server address',
        'http://192.168.1.20:3000',
        'Add',
      );
      expect(
        find.textContaining('switch on “Allow unencrypted'),
        findsOneWidget,
      );
      expect(harness.controller.settings.addresses, isEmpty);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await typeAndTap(
        tester,
        'Server address',
        'http://192.168.1.20:3000',
        'Add',
      );
      expect(find.text('1.  http://192.168.1.20:3000'), findsOneWidget);
      expect(find.text('Home network address'), findsOneWidget);
    });

    testWidgets('addresses can be reordered and removed', (tester) async {
      final harness = AppHarness();
      await harness.start(tester);
      await typeAndTap(
        tester,
        'Server address',
        'https://a.example.org',
        'Add',
      );
      await typeAndTap(
        tester,
        'Server address',
        'https://b.example.org',
        'Add',
      );

      await tester.tap(find.byTooltip('Move up').last);
      await tester.pumpAndSettle();
      expect(harness.controller.settings.addresses, [
        'https://b.example.org',
        'https://a.example.org',
      ]);

      await tester.tap(find.byTooltip('Remove address').first);
      await tester.pumpAndSettle();
      expect(harness.controller.settings.addresses, ['https://a.example.org']);
    });

    testWidgets('a wrong key shows a message and stores nothing', (
      tester,
    ) async {
      final harness = AppHarness();
      await harness.start(tester);
      await typeAndTap(
        tester,
        'Server address',
        'https://sure.example.ts.net',
        'Add',
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      await typeAndTap(tester, 'API key', otherKey, 'Connect');
      expect(find.textContaining('does not accept this key'), findsOneWidget);
      expect(harness.store.values.containsKey('api_key'), isFalse);
      expect(find.textContaining('Online'), findsNothing);
    });

    testWidgets('the key field hides the key until asked', (tester) async {
      await AppHarness().start(tester);
      await typeAndTap(
        tester,
        'Server address',
        'https://sure.example.ts.net',
        'Add',
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      EditableText editable() =>
          tester.widget<EditableText>(find.byType(EditableText));
      expect(editable().obscureText, isTrue);
      expect(editable().autocorrect, isFalse);
      expect(editable().enableSuggestions, isFalse);
      await tester.tap(find.byTooltip('Show key'));
      await tester.pump();
      expect(editable().obscureText, isFalse);
    });

    testWidgets('offline while entering the key: explained, not stored', (
      tester,
    ) async {
      final harness = AppHarness();
      await harness.start(tester);
      await typeAndTap(
        tester,
        'Server address',
        'https://sure.example.ts.net',
        'Add',
      );
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      harness.sure.upHosts.clear();

      await typeAndTap(tester, 'API key', testKey, 'Connect');
      expect(find.textContaining('not reachable right now'), findsOneWidget);
      expect(harness.store.values.containsKey('api_key'), isFalse);
    });
  });

  group('opening the app later', () {
    testWidgets('offline: straight to home, says offline, no login (step 3)', (
      tester,
    ) async {
      final sure = FakeSure(); // nothing reachable
      final harness = AppHarness(
        sure: sure,
        store: MemorySecretStore(setUpStorage()),
      );
      await harness.start(tester);

      expect(find.textContaining('Offline'), findsOneWidget);
      await openStatusCard(tester);
      expect(
        find.textContaining('keeps working without a connection'),
        findsOneWidget,
      );
      expect(find.text('Family: Test Family'), findsOneWidget);
      expect(find.text('Connect to Sure'), findsNothing);
      expect(find.text('API key'), findsNothing);
    });

    testWidgets('online: connected', (tester) async {
      final harness = AppHarness(store: MemorySecretStore(setUpStorage()));
      await harness.start(tester);
      expect(find.textContaining('Online, updated'), findsOneWidget);
      expect(find.textContaining('Last checked at'), findsNothing);
      await openStatusCard(tester);
      expect(find.textContaining('Last checked at'), findsOneWidget);
      expect(find.textContaining('Balances'), findsOneWidget);
    });

    testWidgets('revoked key: red message, then a new key works (steps 4, 5)', (
      tester,
    ) async {
      final sure = FakeSure()
        ..upHosts.add('sure.example.ts.net')
        ..validKeys.clear()
        ..validKeys.add(otherKey);
      final harness = AppHarness(
        sure: sure,
        store: MemorySecretStore(setUpStorage()),
      );
      await harness.start(tester);

      expect(find.text('Your key no longer works'), findsOneWidget);
      await openStatusCard(tester);
      expect(
        find.textContaining('Nothing on this phone was deleted'),
        findsOneWidget,
      );
      expect(harness.store.values['api_key'], testKey, reason: 'not deleted');

      await tester.tap(find.text('Enter a new key'));
      await tester.pumpAndSettle();
      await typeAndTap(tester, 'API key', otherKey, 'Connect');

      expect(find.textContaining('Online'), findsOneWidget);
      expect(find.text('Your key no longer works'), findsNothing);
      expect(harness.store.values['api_key'], otherKey);
    });

    testWidgets('pull down checks again', (tester) async {
      final sure = FakeSure(); // offline at first
      final harness = AppHarness(
        sure: sure,
        store: MemorySecretStore(setUpStorage()),
      );
      await harness.start(tester);
      expect(find.textContaining('Offline'), findsOneWidget);

      sure.upHosts.add('sure.example.ts.net');
      await tester.fling(
        find.byType(ListView).first,
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Online'), findsOneWidget);
    });

    testWidgets('another family at this address is flagged', (tester) async {
      final sure = FakeSure()
        ..upHosts.add('sure.example.ts.net')
        ..family = 'ffffffff-0000-0000-0000-000000000000';
      final harness = AppHarness(
        sure: sure,
        store: MemorySecretStore(setUpStorage()),
      );
      await harness.start(tester);
      expect(find.text('A different Sure family answered'), findsOneWidget);
      expect(harness.store.values['api_key'], testKey);
    });

    testWidgets('a broken secure storage shows a retry screen', (tester) async {
      final store = MemorySecretStore(setUpStorage())..failing = true;
      final harness = AppHarness(store: store);
      await harness.start(tester);
      expect(
        find.text("The phone's secure storage cannot be read"),
        findsOneWidget,
      );

      store.failing = false;
      harness.sure.upHosts.add('sure.example.ts.net');
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Online'), findsOneWidget);
    });
  });

  group('connection settings', () {
    Future<void> openSettings(WidgetTester tester) async {
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Server and key'));
      await tester.pumpAndSettle();
    }

    testWidgets('remove key: asks first, keeps addresses, back to first-run', (
      tester,
    ) async {
      final harness = AppHarness(store: MemorySecretStore(setUpStorage()));
      await harness.start(tester);
      await openSettings(tester);
      expect(find.text('A key is stored on this phone.'), findsOneWidget);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Remove key'));
      await tester.pumpAndSettle();
      expect(find.text('Remove the key from this phone?'), findsOneWidget);

      // Cancel: nothing happens.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(harness.store.values.containsKey('api_key'), isTrue);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Remove key'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Remove key'));
      await tester.pumpAndSettle();

      expect(harness.store.values.containsKey('api_key'), isFalse);
      expect(find.text('Connect to Sure'), findsOneWidget);
      expect(find.text('1.  https://sure.example.ts.net'), findsOneWidget);
    });

    testWidgets('replace key goes through the key screen', (tester) async {
      final harness = AppHarness(store: MemorySecretStore(setUpStorage()));
      harness.sure.validKeys.add(otherKey);
      await harness.start(tester);
      await openSettings(tester);

      await tester.tap(find.text('Replace key'));
      await tester.pumpAndSettle();
      await typeAndTap(tester, 'API key', otherKey, 'Connect');

      expect(harness.store.values['api_key'], otherKey);
      // Back on the settings screen, with a confirmation.
      expect(find.text('Connected to Test Family'), findsOneWidget);
      expect(find.text('Replace key'), findsOneWidget);
      await tester.pageBack(); // to Settings
      await tester.pumpAndSettle();
      await tester.pageBack(); // to home
      await tester.pumpAndSettle();
      expect(find.textContaining('Online'), findsOneWidget);
    });

    testWidgets('changing addresses re-checks the connection on the way back', (
      tester,
    ) async {
      final harness = AppHarness(store: MemorySecretStore(setUpStorage()));
      await harness.start(tester);
      final before = harness.sure.familyCalls.length;

      await openSettings(tester);
      await typeAndTap(
        tester,
        'Server address',
        'https://b.example.org',
        'Add',
      );
      await tester.pageBack(); // to Settings: the check starts here
      await tester.pumpAndSettle();
      expect(harness.sure.familyCalls.length, before + 1);
      await tester.pageBack(); // to home
      await tester.pumpAndSettle();

      // No change: no extra request.
      await openSettings(tester);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(harness.sure.familyCalls.length, before + 1);
    });
  });
}

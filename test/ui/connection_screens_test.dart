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
      expect(find.text('Secure address'), findsOneWidget);

      await tester.tap(find.text('Test'));
      await tester.pumpAndSettle();
      expect(find.text('Reachable ✓'), findsOneWidget);

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(find.text('How to get a key'), findsOneWidget);

      await typeAndTap(tester, 'API key', testKey, 'Connect');

      // Home: online (M1 test step 2). The family name is on the status card,
      // which opens with a tap on that line.
      expect(find.textContaining('Online · '), findsOneWidget);
      await openStatusCard(tester);
      expect(find.text('Family: Test Family'), findsOneWidget);
      expect(find.text('Using your secure address'), findsOneWidget);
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

    testWidgets('http is refused, also on the home network (plan 9.2)', (
      tester,
    ) async {
      final harness = AppHarness();
      await harness.start(tester);
      for (final text in [
        'http://finance.example.org',
        'http://192.168.1.20:3000',
      ]) {
        await typeAndTap(tester, 'Server address', text, 'Add');
        expect(
          find.textContaining('Unencrypted http:// is not possible'),
          findsOneWidget,
        );
      }
      expect(harness.controller.settings.addresses, isEmpty);
      expect(find.byType(Switch), findsNothing, reason: 'no http opt-in');
    });

    testWidgets('home server: test, compare, trust, connect', (tester) async {
      final harness = AppHarness();
      harness.sure.upHosts.add('192.168.1.20');
      harness.sure.ownCertificates['192.168.1.20'] = homeCertificate;
      await harness.start(tester);

      await typeAndTap(tester, 'Server address', '192.168.1.20', 'Add');
      expect(find.text('1.  https://192.168.1.20'), findsOneWidget);

      // Cancel first: nothing is trusted.
      await tester.tap(find.text('Test'));
      await tester.pumpAndSettle();
      expect(find.text('Trust this server certificate?'), findsOneWidget);
      // Four lines of eight pairs.
      expect(
        find.text(
          'D4:2B:8C:A6:3F:FD:80:A3\n32:A7:91:4F:2B:65:54:EC\n'
          '32:8F:2B:7C:77:E0:9C:15\nDC:7D:E0:60:F7:AB:0C:F2',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(harness.controller.settings.pins, isEmpty);
      expect(
        find.text('Certificate not trusted yet. Tap “Test” to check it.'),
        findsOneWidget,
      );

      // Then trust it.
      await tester.tap(find.text('Test'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Trust'));
      await tester.pumpAndSettle();
      expect(find.text('Reachable ✓'), findsOneWidget);
      expect(harness.controller.settings.pins, {
        'https://192.168.1.20': homeCertificate,
      });

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await typeAndTap(tester, 'API key', testKey, 'Connect');
      expect(find.textContaining('Online · '), findsOneWidget);
      await openStatusCard(tester);
      expect(find.text('Using your home server'), findsOneWidget);
    });

    testWidgets('a key before trusting the certificate is not sent', (
      tester,
    ) async {
      final harness = AppHarness();
      harness.sure.upHosts.add('192.168.1.20');
      harness.sure.ownCertificates['192.168.1.20'] = homeCertificate;
      await harness.start(tester);
      await typeAndTap(tester, 'Server address', '192.168.1.20', 'Add');
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      await typeAndTap(tester, 'API key', testKey, 'Connect');
      expect(
        find.textContaining('certificate is not trusted yet'),
        findsOneWidget,
      );
      expect(harness.sure.requests, isEmpty);
      expect(harness.store.values.containsKey('api_key'), isFalse);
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
      expect(find.text('Remove this address?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-destructive')));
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
      expect(find.textContaining('Online · '), findsOneWidget);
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

      // Short in the header (issue #106), the full title in the box.
      expect(find.text('Key problem'), findsOneWidget);
      await openStatusCard(tester);
      expect(find.text('Your key no longer works'), findsWidgets);
      expect(
        find.textContaining('Nothing on this phone was deleted'),
        findsOneWidget,
      );
      expect(harness.store.values['api_key'], testKey, reason: 'not deleted');

      await tester.tap(find.text('Enter a new key'));
      await tester.pumpAndSettle();
      await typeAndTap(tester, 'API key', otherKey, 'Connect');

      expect(find.textContaining('Online · '), findsOneWidget);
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
      expect(find.text('Wrong family'), findsOneWidget);
      await openStatusCard(tester);
      expect(find.text('A different Sure family answered'), findsWidgets);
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

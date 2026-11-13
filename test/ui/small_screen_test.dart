import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/fake_sure.dart';
import '../support/memory_secret_store.dart';

/// A small phone (360 x 640 dp) with the largest text size: no overflow
/// errors, and the important buttons can be reached by scrolling.
const phone = Size(360, 640);
const bigText = 1.6;

void main() {
  testWidgets('first-run screen with three addresses', (tester) async {
    final harness = AppHarness(
      store: MemorySecretStore({
        'server_settings':
            '{"addresses":["https://long-name.example-tailnet.ts.net",'
            '"http://192.168.100.200:3000","https://third.example.org"],'
            '"allowUnencrypted":true,"lastWorking":null}',
      }),
    );
    await harness.start(tester, size: phone, textScale: bigText);

    expect(tester.takeException(), isNull);
    await tester.scrollUntilVisible(
      find.text('Continue'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('key screen', (tester) async {
    final harness = AppHarness(
      store: MemorySecretStore({
        'server_settings':
            '{"addresses":["https://sure.example.ts.net"],'
            '"allowUnencrypted":false,"lastWorking":null}',
      }),
    );
    await harness.start(tester, size: phone, textScale: bigText);
    await tester.scrollUntilVisible(
      find.text('Continue'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('How to get a key'), findsOneWidget);
    // The key screen is on top of the first-run screen, which stays below it.
    final scrollable = find
        .descendant(
          of: find.byType(Scaffold).last,
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.byType(TextField),
      200,
      scrollable: scrollable,
    );
    await tester.enterText(find.byType(TextField), testKey);
    await tester.scrollUntilVisible(
      find.widgetWithText(FilledButton, 'Connect'),
      200,
      scrollable: scrollable,
    );
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Connect'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Connect'));
    await tester.pump(); // "Checking the key…" state
    expect(tester.takeException(), isNull);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('home in every state, and the settings screen', (tester) async {
    for (final status in [200, 401, 403, 429, 500]) {
      final sure = FakeSure()
        ..upHosts.add('sure.example.ts.net')
        ..familyStatus = status == 200 ? null : status;
      final harness = AppHarness(
        sure: sure,
        store: MemorySecretStore(setUpStorage()),
      );
      await harness.start(tester, size: phone, textScale: bigText);
      expect(tester.takeException(), isNull, reason: 'home $status');

      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'settings $status');
      await tester.tap(find.text('Server and key'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'connection $status');
    }

    // Offline, and a different family.
    for (final sure in [
      FakeSure(),
      FakeSure()
        ..upHosts.add('sure.example.ts.net')
        ..family = 'ffffffff-0000-0000-0000-000000000000',
    ]) {
      final harness = AppHarness(
        sure: sure,
        store: MemorySecretStore(setUpStorage()),
      );
      await harness.start(tester, size: phone, textScale: bigText);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('home with accounts and the account chooser', (tester) async {
    final sure = FakeSure()
      ..upHosts.add('sure.example.ts.net')
      ..setAccount(
        'a1',
        'Test Wallet with a very long name that has to wrap around',
        cents: 123456789012,
      )
      ..setAccount('a2', 'Test Savings', cents: -5000)
      ..setAccount('a3', 'Test Dollars', cents: 1000, currency: 'USD')
      ..setAccount('a4', 'Test Vanishing Cash Box', cents: 1250)
      ..setAccount(
        'a5',
        'Another quite long account name for the other list',
        type: 'other_asset',
      );
    final harness = AppHarness(
      sure: sure,
      store: MemorySecretStore(setUpStorage()),
    );
    await harness.start(tester, size: phone, textScale: bigText);
    for (final id in ['a1', 'a2', 'a3', 'a4']) {
      await harness.accountsRepo.setSelected(id, true);
    }
    sure.removeAccount('a4');
    await harness.controller.checkConnection(force: true);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'home');

    // A positive step scrolls towards the end of the list. (The history card
    // pushes this button below what is built at first on a small screen.)
    await tester.scrollUntilVisible(
      find.text('Choose accounts'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Choose accounts'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Choose accounts'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'chooser');

    final scrollable = find
        .descendant(
          of: find.byType(Scaffold).last,
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.textContaining('are not offered'),
      200,
      scrollable: scrollable,
    );
    expect(tester.takeException(), isNull, reason: 'chooser bottom');
  });
}

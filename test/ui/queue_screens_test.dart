// M4 test steps, as automated widget tests (with a fake server, not the real
// one): airplane mode, closing the app, coming back online, a stopped server,
// and the duplicate test. Plus the waiting-and-problems screen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/entry.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';

void main() {
  late DateTime now;
  setUp(() => now = DateTime(2026, 11, 13, 9, 15));

  Future<AppHarness> openApp(
    WidgetTester tester, {
    bool offline = false,
    Size size = const Size(400, 1400),
    double textScale = 1,
  }) => startedApp(
    tester,
    clock: () => now,
    offlineAtStart: offline,
    size: size,
    textScale: textScale,
  );

  /// Adds an entry through the form: amount, category Food, Save.
  Future<void> addEntry(WidgetTester tester, String amount) async {
    // Entries saved in the same instant would have no order; real ones do.
    now = now.add(const Duration(seconds: 1));
    await openForm(tester);
    await typeAmount(tester, amount);
    await pickCategory(tester, 'Food');
    await save(tester);
    // Let the message at the bottom go away (it would cover the + button on a
    // small screen).
    await tester.pump(const Duration(seconds: 12));
  }

  /// What a user sees about waiting entries on the home screen.
  Finder waiting(int n) => find.textContaining(
    n == 1
        ? '1 entry is waiting to be sent to Sure'
        : '$n entries are waiting to be sent to Sure',
  );

  /// The app is closed: its timers are gone with it.
  void closeApp(AppHarness harness) => harness.sync.appPaused();

  group('M4 step 1: airplane mode, add 3 entries', () {
    testWidgets('home shows 3 waiting, "unsynced for …" counts up, the '
        'account shows what is waiting, the banner is red', (tester) async {
      final harness = await openApp(tester, offline: true);
      await addEntry(tester, '10,00');
      await addEntry(tester, '12,50');
      await addEntry(tester, '11,00');
      await tester.pumpAndSettle(const Duration(seconds: 1));

      expect(waiting(3), findsOneWidget);
      expect(
        find.text('Oldest entry: unsynced for less than 1 min'),
        findsOneWidget,
      );
      expect(
        find.text('The server cannot be reached right now.'),
        findsOneWidget,
      );
      // The red card (decision Q5).
      final card = tester.widget<Card>(
        find.ancestor(of: waiting(3), matching: find.byType(Card)),
      );
      final theme = Theme.of(tester.element(find.byType(Scaffold).first));
      expect(card.color, theme.colorScheme.errorContainer);
      // Next to the server balance, never added to it (decision Q18).
      expect(find.text('-33,50$nbsp€ waiting on this phone'), findsOneWidget);
      expect(find.text('1.234,56$nbsp€'), findsOneWidget);
      expect(harness.sure.createCalls, isEmpty);

      // A minute later the line has counted up by itself.
      now = now.add(const Duration(minutes: 1));
      await tester.pump(const Duration(seconds: 31));
      expect(
        find.text('Oldest entry: unsynced for 1 min'),
        findsOneWidget,
        reason: 'it counts up while the app is open',
      );
      now = now.add(const Duration(hours: 2, minutes: 13));
      await tester.pump(const Duration(seconds: 31));
      expect(
        find.text('Oldest entry: unsynced for 2 h 14 min'),
        findsOneWidget,
      );
      closeApp(harness);
    });
  });

  group('M4 step 2 and 3: close, reopen, then back online', () {
    testWidgets('after closing and reopening still 3 waiting; with the server '
        'reachable again all 3 arrive, once, and the card goes', (
      tester,
    ) async {
      final harness = await openApp(tester, offline: true);
      await addEntry(tester, '10,00');
      await addEntry(tester, '12,50');
      await addEntry(tester, '11,00');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      final sure = harness.sure;

      // Step 2: force-close and reopen (still offline).
      closeApp(harness);
      now = now.add(const Duration(minutes: 5));
      await harness.start(tester, size: const Size(400, 1400));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(waiting(3), findsOneWidget);
      expect(
        find.text('Oldest entry: unsynced for 5 min'),
        findsOneWidget,
        reason: 'the time since saving survives closing the app',
      );
      expect(sure.createCalls, isEmpty);
      closeApp(harness);

      // Step 3: airplane mode off, open the app.
      sure.upHosts.add('sure.example.ts.net');
      await harness.start(tester, size: const Size(400, 1400));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(waiting(3), findsNothing);
      expect(find.textContaining('waiting on this phone'), findsNothing);
      expect(sure.transactions, hasLength(3));
      expect(sure.createCalls, hasLength(3), reason: 'once each');
      expect(sure.createdBodies.map((b) => b['amount']).toList(), [
        '10.00',
        '12.50',
        '11.00',
      ], reason: 'oldest first');
      expect(await harness.env.entries.countNotSynced(), 0);
      await finish(tester);
    });
  });

  group('M4 step 4: the server is stopped, then started again', () {
    testWidgets('red banner while it is down; reopening syncs the entry and '
        'the banner clears', (tester) async {
      final harness = await openApp(tester);
      final sure = harness.sure;
      sure.upHosts.clear(); // docker stop …
      await addEntry(tester, '12,50');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(waiting(1), findsOneWidget);
      final banner = find.text('The server cannot be reached right now.');
      expect(banner, findsOneWidget);
      closeApp(harness);

      sure.upHosts.add('sure.example.ts.net'); // … and started again
      await harness.start(tester, size: const Size(400, 1400));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(banner, findsNothing);
      expect(waiting(1), findsNothing);
      expect(sure.transactions, hasLength(1));
      await finish(tester);
    });

    testWidgets('a server that answers with an error: the entry waits, with '
        'a red note, and the key is not blamed', (tester) async {
      final harness = await openApp(tester);
      harness.sure.unwritableAccounts.add('a1');
      await addEntry(tester, '12,50');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(waiting(1), findsOneWidget);
      expect(
        find.text('The last try did not work. Open the list to see why.'),
        findsOneWidget,
      );
      await finish(tester);
    });
  });

  group('M4 step 5: duplicate test', () {
    testWidgets('airplane mode right after Save, app closed, later sync: '
        'exactly one copy on the server', (tester) async {
      final harness = await openApp(tester);
      final sure = harness.sure;
      // The request reaches Sure, but the answer never comes back.
      sure.loseCreateResponses = 1;
      await openForm(tester);
      await typeAmount(tester, '12,50');
      await pickCategory(tester, 'Food');
      await save(tester);
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(sure.transactions, hasLength(1));
      expect(waiting(1), findsOneWidget);
      closeApp(harness); // before any retry

      await harness.start(tester, size: const Size(400, 1400));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(waiting(1), findsNothing);
      expect(sure.transactions, hasLength(1), reason: 'still exactly one');
      expect(sure.createCalls, hasLength(2));
      expect(sure.createdBodies[0]['external_id'], isNotEmpty);
      expect(
        sure.createdBodies[1]['external_id'],
        sure.createdBodies[0]['external_id'],
      );
      await finish(tester);
    });

    testWidgets('the app stays open: the retry after 10 s finds the same '
        'entry on the server and does not create a second', (tester) async {
      final harness = await openApp(tester);
      final sure = harness.sure;
      sure.loseCreateResponses = 1;
      await addEntry(tester, '12,50'); // includes 12 s of waiting
      expect(waiting(1), findsNothing, reason: 'the retry has synced it');
      expect(sure.transactions, hasLength(1));
      expect(sure.createCalls, hasLength(2));
      expect(await harness.env.entries.countNotSynced(), 0);
      await finish(tester);
    });
  });

  group('coming back to the app and leaving it (plan 6.1 and 6.3)', () {
    int probes(AppHarness harness) =>
        harness.sure.requests.where((r) => r.url.path.endsWith('/up')).length;

    testWidgets('coming back to the foreground sends what waits', (
      tester,
    ) async {
      final harness = await openApp(tester, offline: true);
      await addEntry(tester, '12,50');
      expect(waiting(1), findsOneWidget);
      harness.sure.upHosts.add('sure.example.ts.net');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 2)); // past the 60 s rule
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(waiting(1), findsNothing);
      expect(harness.sure.transactions, hasLength(1));
      await finish(tester);
    });

    testWidgets('in the background nothing waits or retries', (tester) async {
      final harness = await openApp(tester, offline: true);
      await addEntry(tester, '12,50');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      final before = probes(harness);
      harness.sure.requests.clear();
      await tester.pump(const Duration(minutes: 5));
      expect(
        harness.sure.requests,
        isEmpty,
        reason: 'no timers in the background',
      );
      expect(before, greaterThan(0));
    });
  });

  group('401 and 403: the key is the problem', () {
    testWidgets('the entry stays, and the home screen says it is the key', (
      tester,
    ) async {
      final harness = await openApp(tester);
      harness.sure.validKeys.clear(); // revoked in Sure
      await addEntry(tester, '12,50');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(waiting(1), findsOneWidget);
      expect(
        find.text('Your key does not work, so nothing can be sent.'),
        findsOneWidget,
      );
      await openStatusCard(tester);
      expect(find.text('Enter a new key'), findsOneWidget);
      expect(await harness.env.entries.countNotSynced(), 1);
      await finish(tester);
    });
  });

  group('the waiting-and-problems screen', () {
    Future<void> openList(WidgetTester tester) async {
      await tester.ensureVisible(find.text('Show list'));
      await tester.tap(find.text('Show list'));
      await tester.pumpAndSettle(const Duration(seconds: 1));
    }

    testWidgets('lists every waiting entry with its state in plain words', (
      tester,
    ) async {
      final harness = await openApp(tester, offline: true);
      await addEntry(tester, '10,00');
      await addEntry(tester, '12,50');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      await openList(tester);

      expect(find.text('Waiting and problems'), findsOneWidget);
      expect(find.text('-10,00$nbsp€'), findsOneWidget);
      expect(find.text('-12,50$nbsp€'), findsOneWidget);
      expect(find.textContaining('Test Wallet · Food · '), findsNWidgets(2));
      expect(find.text('Unsynced for less than 1 min'), findsNWidgets(2));
      expect(
        find.text(
          'Not sent: the server could not be reached. It is sent when it can be.',
        ),
        findsNWidgets(2),
      );
      expect(harness.sure.createCalls, isEmpty);
      closeApp(harness);
    });

    testWidgets('"Try sending now" sends them and the list becomes empty', (
      tester,
    ) async {
      final harness = await openApp(tester, offline: true);
      await addEntry(tester, '10,00');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      await openList(tester);
      harness.sure.upHosts.add('sure.example.ts.net');
      await tester.tap(find.text('Try sending now'));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.text('Nothing is waiting'), findsOneWidget);
      expect(harness.sure.transactions, hasLength(1));
      await finish(tester);
    });

    testWidgets('three server errors in a row: needs attention, kept, and '
        '"try this entry again" after the fix', (tester) async {
      final harness = await openApp(tester);
      final sure = harness.sure..unwritableAccounts.add('a1');
      await addEntry(tester, '12,50');
      await harness.sync.syncNow();
      await harness.sync.syncNow();
      await tester.pumpAndSettle(const Duration(seconds: 1));

      expect(find.text('1 entry needs your attention'), findsOneWidget);
      await openList(tester);
      expect(
        find.textContaining('Sure kept reporting an error, so the app stopped'),
        findsOneWidget,
      );
      sure.requests.clear();
      await harness.sync.syncNow();
      expect(sure.createCalls, isEmpty, reason: 'not sent again by itself');

      // The owner shares the account with full control, then taps the button.
      sure.unwritableAccounts.clear();
      await tester.tap(find.text('Try this entry again'));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.text('Nothing is waiting'), findsOneWidget);
      expect(sure.transactions, hasLength(1));
      await finish(tester);
    });

    testWidgets('a category that is gone on the server: not sent, and said '
        'so', (tester) async {
      final harness = await openApp(tester, offline: true);
      await addEntry(tester, '12,50');
      harness.sure
        ..upHosts.add('sure.example.ts.net')
        ..removeCategory('c-food');
      now = now.add(const Duration(minutes: 5));
      await harness.controller.checkConnection(
        force: true,
        refreshLookups: true,
      );
      await harness.sync.syncNow();
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.text('1 entry needs your attention'), findsOneWidget);
      await openList(tester);
      expect(
        find.text(
          'The category of this entry no longer exists on the server, so it is not sent.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Try this entry again'),
        findsNothing,
        reason: 'trying again cannot bring the category back',
      );
      expect(harness.sure.createCalls, isEmpty);
      expect(await harness.env.entries.countNotSynced(), 1);
      await finish(tester);
    });

    testWidgets('an entry Sure rejected (422) is kept and shows its code', (
      tester,
    ) async {
      final harness = await openApp(tester);
      harness.sure.removeCategory('c-food'); // the phone does not know yet
      await addEntry(tester, '12,50');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      await openList(tester);
      expect(
        find.textContaining('Sure rejected this entry (validation_failed)'),
        findsOneWidget,
      );
      final entries = await harness.env.entries.loadNotSynced();
      expect(entries.single.syncState, SyncState.needsAttention);
      await finish(tester);
    });
  });

  group('small screen, largest text', () {
    testWidgets('the queue card and the waiting screen do not overflow', (
      tester,
    ) async {
      final harness = await openApp(
        tester,
        offline: true,
        size: const Size(360, 640),
        textScale: 1.6,
      );
      await addEntry(tester, '10,00');
      await addEntry(tester, '12,50');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.text('Show list'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(find.text('Show list')); // clear of the +
      await tester.pumpAndSettle(const Duration(seconds: 1));
      await tester.tap(find.text('Show list'));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(find.text('Waiting and problems'), findsOneWidget);
      closeApp(harness);
    });
  });

  group('issue #41: the status line colours and the pending count', () {
    Color colorOf(WidgetTester tester, String text) =>
        tester.widget<Text>(find.textContaining(text)).style!.color!;

    testWidgets('online is green and shows no count', (tester) async {
      final harness = await openApp(tester);
      await tester.pumpAndSettle();
      final scheme = Theme.of(
        tester.element(find.byKey(const Key('status-line'))),
      ).colorScheme;
      expect(find.textContaining('Online, updated'), findsOneWidget);
      expect(find.textContaining('pending'), findsNothing);
      final green = colorOf(tester, 'Online, updated');
      expect(green, Colors.green.shade400); // dark theme is the default
      expect(green, isNot(scheme.error));
      closeApp(harness);
    });

    testWidgets('offline with nothing waiting is grey, with entries waiting '
        'it is red and counts them', (tester) async {
      final harness = await openApp(tester, offline: true);
      await tester.pumpAndSettle();
      final scheme = Theme.of(
        tester.element(find.byKey(const Key('status-line'))),
      ).colorScheme;
      expect(find.textContaining('Offline, updated'), findsOneWidget);
      expect(find.textContaining('pending'), findsNothing);
      expect(colorOf(tester, 'Offline, updated'), scheme.onSurfaceVariant);

      await addEntry(tester, '10,00');
      await addEntry(tester, '12,50');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.textContaining('Offline, updated'), findsOneWidget);
      expect(find.textContaining(', 2 pending'), findsOneWidget);
      expect(colorOf(tester, 'Offline, updated'), scheme.error);
      closeApp(harness);
    });

    testWidgets('a tap opens the full status in a box of the same colour, '
        'a second tap closes it', (tester) async {
      final harness = await openApp(tester, offline: true);
      await addEntry(tester, '10,00');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      final scheme = Theme.of(
        tester.element(find.byKey(const Key('status-line'))),
      ).colorScheme;
      expect(find.byKey(const Key('status-box')), findsNothing);

      await openStatusCard(tester);
      final box = tester.widget<Container>(find.byKey(const Key('status-box')));
      final decoration = box.decoration! as BoxDecoration;
      expect(
        decoration.color!.toARGB32() & 0x00FFFFFF,
        scheme.error.toARGB32() & 0x00FFFFFF,
      );
      expect(find.text('Offline'), findsOneWidget); // the title in the box
      expect(
        find.descendant(
          of: find.byKey(const Key('status-box')),
          matching: find.text('1 entry is waiting to be sent to Sure'),
        ),
        findsOneWidget,
      );
      expect(find.text('Check again'), findsOneWidget);

      await closeStatusCard(tester);
      expect(find.byKey(const Key('status-box')), findsNothing);
      expect(find.text('Check again'), findsNothing);
      closeApp(harness);
    });

    testWidgets('a day other than today is shown in the line', (tester) async {
      // The fake clock is a few days before the real one, so the line shows
      // the date as well as the time.
      final harness = await openApp(tester, offline: true);
      await tester.pumpAndSettle();
      final text = tester
          .widget<Text>(find.textContaining('Offline, updated'))
          .data!;
      expect(text, matches(RegExp(r'updated .*2026.* 9:15 AM')));
      closeApp(harness);
    });
  });
}

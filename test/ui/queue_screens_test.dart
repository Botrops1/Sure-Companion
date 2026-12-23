// M4 test steps, as automated widget tests (with a fake server, not the real
// one): airplane mode, closing the app, coming back online, a stopped server,
// and the duplicate test. Plus the waiting-and-problems screen.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/app/sure_tokens.dart';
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

  /// What a user sees about waiting entries on the home screen: it is inside
  /// the status box, which opens with a tap on the status line (issue #46).
  Finder waiting(int n) => find.textContaining(
    n == 1
        ? '1 transaction is waiting to be sent to Sure'
        : '$n transactions are waiting to be sent to Sure',
  );

  Color colorOfLine(WidgetTester tester, String text) =>
      tester.widget<Text>(find.textContaining(text)).style!.color!;

  /// The app is closed: its timers are gone with it.
  void closeApp(AppHarness harness) => harness.sync.appPaused();

  group('M4 step 1: airplane mode, add 3 entries', () {
    testWidgets('home shows 3 pending, the box has "unsynced for …" which '
        'counts up, the account shows what is waiting, the line is red', (
      tester,
    ) async {
      final harness = await openApp(tester, offline: true);
      await addEntry(tester, '10,00');
      await addEntry(tester, '12,50');
      await addEntry(tester, '11,00');
      await tester.pumpAndSettle(const Duration(seconds: 1));

      // Folded: only the one line, red, with the count (issue #46).
      final scheme = Theme.of(
        tester.element(find.byKey(const Key('status-line'))),
      ).colorScheme;
      expect(find.textContaining(' · 3 pending'), findsOneWidget);
      expect(waiting(3), findsNothing);
      expect(find.text('Show list'), findsNothing);
      expect(find.byType(Card), findsWidgets); // the accounts, not a red card
      await openStatusCard(tester);
      expect(waiting(3), findsOneWidget);
      expect(
        find.text('Oldest transaction: unsynced for less than 1 min'),
        findsOneWidget,
      );
      // The box says why nothing is sent (decision Q5), once.
      expect(
        find.text(
          'The server is not reachable right now. The app keeps working '
          'without a connection.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('The server cannot be reached right now.'),
        findsNothing,
      );
      final box = tester.widget<Container>(find.byKey(const Key('status-box')));
      expect(
        ((box.decoration! as BoxDecoration).color!.toARGB32()) & 0x00FFFFFF,
        scheme.error.toARGB32() & 0x00FFFFFF,
        reason: 'red while the server cannot be reached',
      );
      // Next to the server balance, never added to it (decision Q18).
      expect(find.text('-33,50$nbsp€ waiting on this phone'), findsOneWidget);
      expect(find.text('1.234,56$nbsp€'), findsOneWidget);
      expect(harness.sure.createCalls, isEmpty);

      // A minute later the line has counted up by itself.
      now = now.add(const Duration(minutes: 1));
      await tester.pump(const Duration(seconds: 31));
      expect(
        find.text('Oldest transaction: unsynced for 1 min'),
        findsOneWidget,
        reason: 'it counts up while the app is open',
      );
      now = now.add(const Duration(hours: 2, minutes: 13));
      await tester.pump(const Duration(seconds: 31));
      expect(
        find.text('Oldest transaction: unsynced for 2 h 14 min'),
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
      expect(find.textContaining(' · 3 pending'), findsOneWidget);
      await openStatusCard(tester);
      expect(waiting(3), findsOneWidget);
      expect(
        find.text('Oldest transaction: unsynced for 5 min'),
        findsOneWidget,
        reason: 'the time since saving survives closing the app',
      );
      expect(sure.createCalls, isEmpty);
      closeApp(harness);

      // Step 3: airplane mode off, open the app.
      sure.upHosts.add('sure.example.ts.net');
      await harness.start(tester, size: const Size(400, 1400));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.textContaining('pending'), findsNothing);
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
      expect(find.textContaining(' · 1 pending'), findsOneWidget);
      await openStatusCard(tester);
      expect(waiting(1), findsOneWidget);
      final banner = find.text(
        'The server is not reachable right now. The app keeps working '
        'without a connection.',
      );
      expect(banner, findsOneWidget);
      closeApp(harness);

      sure.upHosts.add('sure.example.ts.net'); // … and started again
      await harness.start(tester, size: const Size(400, 1400));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(banner, findsNothing);
      expect(find.textContaining('pending'), findsNothing);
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
      // Online, but the line is red: a failed try is a problem (decision Q5),
      // so it cannot hide behind a folded green line.
      final scheme = Theme.of(
        tester.element(find.byKey(const Key('status-line'))),
      ).colorScheme;
      expect(find.textContaining('Online · '), findsOneWidget);
      expect(colorOfLine(tester, 'Online · '), scheme.error);
      await openStatusCard(tester);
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
      expect(find.textContaining(' · 1 pending'), findsOneWidget);
      closeApp(harness); // before any retry

      await harness.start(tester, size: const Size(400, 1400));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.textContaining('pending'), findsNothing);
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
      expect(
        find.textContaining('pending'),
        findsNothing,
        reason: 'the retry has synced it',
      );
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
      expect(find.textContaining(' · 1 pending'), findsOneWidget);
      harness.sure.upHosts.add('sure.example.ts.net');

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      now = now.add(const Duration(minutes: 2)); // past the 60 s rule
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.textContaining('pending'), findsNothing);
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
      // The header names the problem; the box has the count (issue #106).
      expect(find.text('Key problem'), findsOneWidget);
      await openStatusCard(tester);
      expect(find.textContaining(', 1 pending'), findsOneWidget);
      expect(waiting(1), findsOneWidget);
      // The box says it once: the key's own explanation, not a second line.
      expect(find.textContaining('key'), findsWidgets);
      expect(
        find.text('Your key does not work, so nothing can be sent.'),
        findsNothing,
      );
      expect(find.text('Enter a new key'), findsOneWidget);
      expect(await harness.env.entries.countNotSynced(), 1);
      await finish(tester);
    });
  });

  group('the waiting-and-problems screen', () {
    Future<void> openList(WidgetTester tester) => openWaitingList(tester);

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
      expect(find.textContaining(' · Test Wallet · Food'), findsNWidgets(2));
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
        '"try this transaction again" after the fix', (tester) async {
      final harness = await openApp(tester);
      final sure = harness.sure..unwritableAccounts.add('a1');
      await addEntry(tester, '12,50');
      await harness.sync.syncNow();
      await harness.sync.syncNow();
      await tester.pumpAndSettle(const Duration(seconds: 1));

      await openStatusCard(tester);
      expect(find.text('1 transaction needs your attention'), findsOneWidget);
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
      await tester.tap(find.text('Try this transaction again'));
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
      await openStatusCard(tester);
      expect(find.text('1 transaction needs your attention'), findsOneWidget);
      await openList(tester);
      expect(
        find.text(
          'The category of this transaction no longer exists on the server, so it is not sent.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Try this transaction again'),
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
        find.textContaining(
          'Sure rejected this transaction (validation_failed)',
        ),
        findsOneWidget,
      );
      final entries = await harness.env.entries.loadNotSynced();
      expect(entries.single.syncState, SyncState.needsAttention);
      await finish(tester);
    });
  });

  group('small screen, largest text', () {
    testWidgets('the status box with the queue and the waiting screen do not '
        'overflow', (tester) async {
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
      await openStatusCard(tester);
      expect(tester.takeException(), isNull);
      expect(find.text('Show list'), findsOneWidget);
      expect(find.text('Try now'), findsOneWidget);
      await openWaitingList(tester);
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
      expect(find.textContaining('Online · '), findsOneWidget);
      expect(find.textContaining('pending'), findsNothing);
      final green = colorOf(tester, 'Online · ');
      // Sure's green (issue #101); the dark theme is the default.
      expect(green, SureTokens.dark.success);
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
      expect(find.textContaining('Offline · '), findsOneWidget);
      expect(find.textContaining('pending'), findsNothing);
      expect(colorOf(tester, 'Offline · '), scheme.onSurfaceVariant);

      await addEntry(tester, '10,00');
      await addEntry(tester, '12,50');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.textContaining('Offline · '), findsOneWidget);
      expect(find.textContaining(' · 2 pending'), findsOneWidget);
      expect(colorOf(tester, 'Offline · '), scheme.error);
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
      // The status line above the box says it; the box does not repeat it.
      expect(
        find.descendant(
          of: find.byKey(const Key('status-box')),
          matching: find.textContaining('Offline'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('status-box')),
          matching: find.text('1 transaction is waiting to be sent to Sure'),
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
      // The last check was yesterday by the app's clock, so the line shows
      // the date (in the family's format, issue #86) as well as the time.
      final harness = await openApp(tester, offline: true);
      now = DateTime(2026, 11, 14, 8, 0);
      // Any rebuild shows the new day; the line has no timer of its own.
      await tester.tap(find.byKey(const Key('status-line')));
      await tester.pumpAndSettle();
      final text = tester
          .widget<Text>(find.textContaining('Offline, updated').first)
          .data!;
      expect(text, contains('updated 13.11.2026 9:15 AM'));
      closeApp(harness);
    });
  });

  group('issue #46: the waiting entries are part of the status line', () {
    testWidgets('folded by default: no separate card, no buttons; a tap shows '
        'the queue with "Show list" and "Try now", a second tap folds it', (
      tester,
    ) async {
      final harness = await openApp(tester, offline: true);
      await addEntry(tester, '10,00');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(find.textContaining(' · 1 pending'), findsOneWidget);
      expect(find.byKey(const Key('status-box')), findsNothing);
      expect(waiting(1), findsNothing);
      expect(
        find.text('Oldest transaction: unsynced for less than 1 min'),
        findsNothing,
      );
      expect(find.text('Show list'), findsNothing);
      expect(find.text('Try now'), findsNothing);

      await openStatusCard(tester);
      expect(waiting(1), findsOneWidget);
      expect(find.textContaining('Nothing is lost'), findsOneWidget);
      expect(find.text('Show list'), findsOneWidget);
      expect(find.text('Try now'), findsOneWidget);

      await closeStatusCard(tester);
      expect(waiting(1), findsNothing);
      expect(find.text('Show list'), findsNothing);
      closeApp(harness);
    });

    testWidgets('"Try now" in the box sends what waits', (tester) async {
      final harness = await openApp(tester, offline: true);
      await addEntry(tester, '10,00');
      await tester.pumpAndSettle(const Duration(seconds: 1));
      await openStatusCard(tester);
      harness.sure.upHosts.add('sure.example.ts.net');
      await tester.tap(find.text('Try now'));
      await tester.pumpAndSettle(const Duration(seconds: 1));
      expect(harness.sure.transactions, hasLength(1));
      expect(find.textContaining('pending'), findsNothing);
      expect(waiting(1), findsNothing, reason: 'the queue part is gone');
      expect(find.text('Show list'), findsNothing);
      await finish(tester);
    });

    testWidgets('nothing pending: the box has no queue part at all', (
      tester,
    ) async {
      final harness = await openApp(tester);
      await tester.pumpAndSettle();
      await openStatusCard(tester);
      expect(find.text('Check again'), findsOneWidget);
      expect(find.text('Show list'), findsNothing);
      expect(find.text('Try now'), findsNothing);
      expect(find.textContaining('Nothing is lost'), findsNothing);
      closeApp(harness);
    });

    testWidgets('an entry that needs the user turns an online line red, so '
        'it is not hidden when the box is folded', (tester) async {
      final harness = await openApp(tester);
      harness.sure.unwritableAccounts.add('a1');
      await addEntry(tester, '12,50');
      await harness.sync.syncNow();
      await harness.sync.syncNow();
      await tester.pumpAndSettle(const Duration(seconds: 1));
      final scheme = Theme.of(
        tester.element(find.byKey(const Key('status-line'))),
      ).colorScheme;
      expect(find.textContaining('Online · '), findsOneWidget);
      expect(find.textContaining(' · 1 pending'), findsOneWidget);
      expect(colorOfLine(tester, 'Online · '), scheme.error);
      expect(find.byKey(const Key('status-box')), findsNothing);
      await finish(tester);
    });
  });
}

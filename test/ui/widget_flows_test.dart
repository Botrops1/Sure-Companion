// Home-screen widgets (issue #30), as far as the Dart side goes: what the app
// writes for the widgets, and what happens when a widget opens the app. The
// widgets themselves (Android, Kotlin) were NOT run here; that is for the phone.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/draft.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/shortcut.dart';
import 'package:sure_companion/domain/widget_snapshot.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';
import '../support/fake_sure.dart';
import 'lock_screens_test.dart' show backgroundAndBack, turnLockOn;

FakeSure server() => FakeSure()
  ..upHosts.add('sure.example.ts.net')
  ..setAccount('a1', 'Test Wallet', cents: 123456)
  ..setAccount('a2', 'Test Savings', cents: 5000)
  ..setCategory('c-food', 'Food', color: '#e99537', icon: 'cake');

const bakery = ShortcutDraft(
  label: 'Bakery',
  type: EntryType.expense,
  accountId: 'a1',
  categoryId: 'c-food',
  note: 'Bread',
);

Future<void> settle(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pumpAndSettle();
}

void main() {
  late AppHarness h;

  Future<void> run(
    WidgetTester tester,
    Future<void> Function() body, {
    WidgetLaunchAction? start,
    bool withShortcut = true,
  }) async {
    h = await startedApp(tester, sure: server(), widgetStart: start);
    if (withShortcut) {
      await h.env.shortcuts.create(bakery);
      await tester.pumpAndSettle();
    }
    await body();
    h.sync.appPaused();
    await finish(tester);
  }

  group('what the app writes for the widgets', () {
    testWidgets('accounts, balances and the shortcut with its tile', (
      tester,
    ) async {
      await run(tester, () async {
        await h.widgetSync.flush();
        final snapshot = h.homeWidgets.last!;
        expect(snapshot['locked'], false);
        final accounts = (snapshot['accounts']! as List).cast<Map>();
        expect(
          [for (final a in accounts) a['name']],
          ['Test Wallet', 'Test Savings'],
        );
        expect(accounts.first['balance'], 123456);
        expect(accounts.first['currency'], 'EUR');
        final shortcuts = (snapshot['shortcuts']! as List).cast<Map>();
        expect(shortcuts.single['label'], 'Bakery');
        // One picture per shortcut, under the shortcut's id.
        // ... and one for the drafts button (issue #57).
        expect(h.homeWidgets.lastTiles.keys, [
          shortcuts.single['id'],
          '_drafts',
        ]);
        expect(snapshot['drafts'], 0);
      });
    });

    testWidgets('switching the app lock on removes the balances at once', (
      tester,
    ) async {
      await run(tester, () async {
        await h.widgetSync.flush();
        expect(h.homeWidgets.last!['locked'], false);
        expect(h.homeWidgets.everythingWritten, contains('123456'));

        await turnLockOn(tester);
        await settle(tester);

        final snapshot = h.homeWidgets.last!;
        expect(snapshot['locked'], true);
        final accounts = (snapshot['accounts']! as List).cast<Map>();
        expect(accounts.every((a) => a['balance'] == null), isTrue);
        // The newest file has no amount in it any more.
        expect(h.homeWidgets.updates.last, isNot(contains('123456')));
        expect(h.homeWidgets.updates.last, isNot(contains('5000')));
      });
    });

    testWidgets('a deleted category turns the shortcut tile into a warning', (
      tester,
    ) async {
      await run(tester, () async {
        await h.widgetSync.flush();
        h.sure.categories.removeWhere((c) => c['id'] == 'c-food');
        await h.controller.checkConnection(force: true, refreshLookups: true);
        await settle(tester);
        await h.widgetSync.flush();
        expect(h.renderedTiles.first, WidgetTileKind.category);
        expect(h.renderedTiles.last, WidgetTileKind.problem);
      });
    });
  });

  group('the drafts button (issue #57)', () {
    testWidgets('the app writes how many drafts wait, and draws the button '
        'for that number', (tester) async {
      await run(tester, () async {
        await h.widgetSync.flush();
        expect(h.homeWidgets.last!['drafts'], 0);
        expect(h.renderedDraftCounts.last, 0);

        await h.drafts.create(
          const DraftContent(type: EntryType.expense, date: '2026-11-26'),
        );
        await h.drafts.create(
          const DraftContent(type: EntryType.expense, date: '2026-11-26'),
        );
        await settle(tester);
        await h.widgetSync.flush();
        expect(h.homeWidgets.last!['drafts'], 2);
        expect(h.renderedDraftCounts.last, 2);
      });
    });

    testWidgets('the number is also written while the app lock is on (it is '
        'only a count)', (tester) async {
      await run(tester, () async {
        await h.drafts.create(
          const DraftContent(type: EntryType.expense, date: '2026-11-26'),
        );
        await turnLockOn(tester);
        await settle(tester);
        expect(h.homeWidgets.last!['locked'], true);
        expect(h.homeWidgets.last!['drafts'], 1);
      });
    });
  });

  group('what a tap on a widget does', () {
    testWidgets('the drafts button opens the waiting draft', (tester) async {
      await run(tester, () async {
        await h.drafts.create(
          const DraftContent(
            type: EntryType.expense,
            date: '2026-11-26',
            note: 'Half typed note',
          ),
        );
        await settle(tester);
        h.homeWidgets.tap(const WidgetLaunchAction.drafts());
        await tester.pumpAndSettle();
        expect(find.text('Save'), findsOneWidget);
        expect(
          find.widgetWithText(TextField, 'Half typed note'),
          findsOneWidget,
        );
        // Back goes to the app's home screen, not out of the app.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Save'), findsNothing);
        expect(find.byType(FloatingActionButton), findsOneWidget);
      });
    });

    testWidgets('the drafts button with no draft changes nothing', (
      tester,
    ) async {
      await run(tester, () async {
        h.homeWidgets.tap(const WidgetLaunchAction.drafts());
        await tester.pumpAndSettle();
        expect(find.text('Save'), findsNothing);
        expect(h.widgetLaunch.pending, isNull);
      });
    });

    testWidgets(
      'one account of the budget widget opens a new transaction with that '
      'account, and Back goes to the home screen',
      (tester) async {
        await run(tester, () async {
          h.homeWidgets.tap(const WidgetLaunchAction.account('a2'));
          await tester.pumpAndSettle();
          expect(find.text('Save'), findsOneWidget);
          expect(find.text('Test Savings'), findsWidgets);
          await tester.pageBack();
          await tester.pumpAndSettle();
          expect(find.text('Save'), findsNothing);
          expect(find.byType(FloatingActionButton), findsOneWidget);
        });
      },
    );

    testWidgets('an account that is no longer there gives a message, not a '
        'form', (tester) async {
      await run(tester, () async {
        h.homeWidgets.tap(const WidgetLaunchAction.account('nope'));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('no longer on the home screen'),
          findsOneWidget,
        );
        expect(find.text('Save'), findsNothing);
      });
    });

    testWidgets('"Add transaction" opens the empty entry form', (tester) async {
      await run(tester, () async {
        h.homeWidgets.tap(const WidgetLaunchAction.add());
        await tester.pumpAndSettle();
        expect(find.text('Save'), findsOneWidget);
        expect(find.text('Test Wallet'), findsWidgets);
      });
    });

    testWidgets(
      'a shortcut opens the form prefilled, like on the home screen',
      (tester) async {
        await run(tester, () async {
          final id = h.shortcuts.shortcuts.single.id;
          h.homeWidgets.tap(WidgetLaunchAction.shortcut(id));
          await tester.pumpAndSettle();
          expect(find.text('Save'), findsOneWidget);
          expect(find.widgetWithText(TextField, 'Bread'), findsOneWidget);
        });
      },
    );

    testWidgets('a shortcut that was deleted gives a message, not a form', (
      tester,
    ) async {
      await run(tester, () async {
        h.homeWidgets.tap(const WidgetLaunchAction.shortcut('nope'));
        await tester.pumpAndSettle();
        expect(find.textContaining('was deleted'), findsOneWidget);
        expect(find.text('Save'), findsNothing);
      });
    });

    testWidgets('the same tap is done only once', (tester) async {
      await run(tester, () async {
        h.homeWidgets.tap(const WidgetLaunchAction.add());
        await tester.pumpAndSettle();
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.text('Save'), findsNothing);
        expect(h.widgetLaunch.pending, isNull);
      });
    });

    testWidgets(
      'a tap that arrives while the app is locked waits for the unlock',
      (tester) async {
        await run(tester, () async {
          await turnLockOn(tester);
          await tester.pageBack();
          await tester.pumpAndSettle();

          // The app goes away and comes back: the lock asks, nobody answers yet.
          final answer = Completer<void>();
          h.env.authenticator.hold = answer.future;
          await backgroundAndBack(tester);
          h.homeWidgets.tap(const WidgetLaunchAction.add());
          await tester.pumpAndSettle();
          expect(find.text('Save'), findsNothing, reason: 'still locked');
          expect(h.widgetLaunch.pending, isNotNull, reason: 'it waits');

          answer.complete();
          await tester.pumpAndSettle();
          expect(find.text('Save'), findsOneWidget, reason: 'now it is done');
          expect(h.widgetLaunch.pending, isNull);
        });
      },
    );

    testWidgets(
      'a request that started the app is done once the app is ready',
      (tester) async {
        await run(tester, () async {
          await tester.pumpAndSettle();
          expect(find.text('Save'), findsOneWidget);
        }, start: const WidgetLaunchAction.add());
      },
    );
  });
}

// M7 test steps, as automated widget tests (with a fake server, not the real
// one): making, listing, changing and deleting a transfer between two accounts.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/api_transaction.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/transfer.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';
import '../support/fake_sure.dart';

AppHarness? _current;

void uiTest(String name, Future<void> Function(WidgetTester tester) body) {
  testWidgets(name, (tester) async {
    await body(tester);
    _current?.sync.appPaused();
    await finish(tester);
  });
}

/// A waiting entry in the history: a clock badge on its icon, and the words
/// for a screen reader (issue #87, U24; it was a third line of text).
Finder waitingMark(String text) => find.byWidgetPredicate(
  (w) => w is Semantics && (w.properties.label?.startsWith(text) ?? false),
);

void main() {
  late DateTime now;
  setUp(() => now = DateTime(2026, 11, 13, 9, 15));

  Future<AppHarness> openApp(
    WidgetTester tester, {
    bool offline = false,
    FakeSure? sure,
    Size size = const Size(400, 1400),
    double textScale = 1,
    bool chooseAccounts = true,
  }) async {
    final h = await startedApp(
      chooseAccounts: chooseAccounts,
      tester,
      sure: sure,
      clock: () => now,
      offlineAtStart: offline,
      size: size,
      textScale: textScale,
    );
    _current = h;
    return h;
  }

  String money(String amount) => '$amount$nbsp€';

  Future<void> pickTransfer(WidgetTester tester) async {
    await tester.tap(find.text('Transfer'));
    await tester.pumpAndSettle();
  }

  Future<void> openHistory(WidgetTester tester) async {
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
  }

  group('the form', () {
    uiTest('issue #86 (U17): the note hint of a transfer does not speak of '
        'a category', (tester) async {
      await openApp(tester);
      await openForm(tester);
      expect(
        find.text('If you leave this empty, the category name is used.'),
        findsOneWidget,
      );
      await pickTransfer(tester);
      expect(
        find.text('If you leave this empty, the category name is used.'),
        findsNothing,
      );
      expect(find.textContaining('"Transfer to …"'), findsOneWidget);
      await tester.tap(find.text('Income'));
      await tester.pumpAndSettle();
      expect(
        find.text('If you leave this empty, the category name is used.'),
        findsOneWidget,
      );
    });

    uiTest('M7 step 1: Transfer hides category, merchant and tags, asks for '
        'From and To, and sends two entries', (tester) async {
      final h = await openApp(tester);
      await openForm(tester);
      expect(find.text('Choose a category'), findsOneWidget);
      await pickTransfer(tester);
      expect(find.text('Choose a category'), findsNothing);
      expect(find.text('Merchant'), findsNothing);
      expect(find.text('Tags'), findsNothing);
      expect(find.text('From account'), findsOneWidget);
      expect(find.text('To account'), findsOneWidget);
      expect(
        find.textContaining('Confirm the pair once in the web app'),
        findsOneWidget,
      );

      await typeAmount(tester, '50,00');
      await save(tester);
      expect(find.text('Saved and sent to Sure ✓'), findsOneWidget);
      final bodies = h.sure.createdBodies;
      expect(bodies, hasLength(2));
      expect(bodies[0]['nature'], 'expense');
      expect(bodies[1]['nature'], 'income');
      expect(bodies[0]['amount'], '50.00');
      expect(bodies[0]['account_id'], 'a1');
      expect(bodies[1]['account_id'], 'a2');
      expect(bodies[0]['name'], 'Transfer to Test Savings');
      await finish(tester);
    });

    uiTest('the amount is checked like for an entry, and the To account is '
        'required when there are several to choose from', (tester) async {
      final sure = serverWithAccountsAndCategories()
        ..setAccount('a3', 'Test Cash');
      final h = await openApp(tester, sure: sure);
      await h.env.accounts.setSelected('a3', true);
      await tester.pumpAndSettle();
      await openForm(tester);
      await pickTransfer(tester);
      await save(tester);
      expect(find.text('Choose the account the money goes to'), findsWidgets);
      expect(sure.createCalls, isEmpty);
      // The back button of the open form is still there: nothing was saved.
      expect(find.text('Save'), findsOneWidget);
    });

    uiTest('with one account only, the form says a transfer needs a second '
        'account of the same currency', (tester) async {
      final sure = serverWithAccountsAndCategories();
      final h = await openApp(tester, sure: sure, chooseAccounts: false);
      await h.env.accounts.setSelected('a1', true);
      await tester.pumpAndSettle();
      await openForm(tester);
      await pickTransfer(tester);
      expect(
        find.textContaining('needs a second account with the same currency'),
        findsOneWidget,
      );
    });

    uiTest('accounts of another currency are not offered as the target', (
      tester,
    ) async {
      final sure = serverWithAccountsAndCategories()
        ..setAccount('a3', 'Test Dollars', currency: 'USD');
      final h = await openApp(tester, sure: sure);
      await h.env.accounts.setSelected('a3', true);
      await tester.pumpAndSettle();
      await openForm(tester);
      await pickTransfer(tester);
      // Only the Savings account has the same currency: it is preselected and
      // the dollar account is not in the list.
      await tester.tap(find.byKey(const ValueKey('to-account-a1-a2')));
      await tester.pumpAndSettle();
      expect(find.text('Test Dollars'), findsNothing);
    });
  });

  group('the lists', () {
    uiTest('M7 step 1 (offline): one transfer is one waiting entry, one card '
        'on the waiting screen and one line in the history', (tester) async {
      final h = await openApp(tester, offline: true);
      await openForm(tester);
      await pickTransfer(tester);
      await typeAmount(tester, '50,00');
      await save(tester);
      expect(
        find.text(
          'Saved on this phone. The server is not reachable, so it was not sent.',
        ),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Folded: the count is in the one status line; the sentence is in the box.
      expect(find.textContaining(' · 1 pending'), findsOneWidget);
      await openStatusCard(tester);
      expect(
        find.text('1 transaction is waiting to be sent to Sure'),
        findsOneWidget,
      );
      // Under each account the effect on that account.
      expect(
        find.text('-${money('50,00')} waiting on this phone'),
        findsOneWidget,
      );
      expect(find.textContaining('waiting on this phone'), findsNWidgets(2));

      await openWaitingList(tester);
      expect(find.text('Transfer: Test Wallet → Test Savings'), findsOneWidget);
      expect(find.text(money('50,00')), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await closeStatusCard(tester);

      await openHistory(tester);
      expect(find.text('Transfer: Test Wallet → Test Savings'), findsOneWidget);
      expect(find.byKey(const ValueKey('entry-badge-waiting')), findsOneWidget);
      expect(waitingMark('Waiting · unsynced for'), findsOneWidget);

      // Back online: both halves arrive once.
      h.sure.upHosts.add('sure.example.ts.net');
      await h.sync.syncNow();
      await tester.pumpAndSettle();
      expect(h.sure.transactions, hasLength(2));
    });

    uiTest('a synced transfer is one line in the history; filtering by either '
        'account shows it', (tester) async {
      final h = await openApp(tester);
      await h.env.entries.createTransferLocal(_draft());
      await h.sync.syncNow();
      await h.sync.refresh();
      await tester.pumpAndSettle();
      await openHistory(tester);
      expect(find.text('Transfer: Test Wallet → Test Savings'), findsOneWidget);
      // Not green or red, no sign.
      expect(find.text(money('50,00')), findsOneWidget);

      // The filters (issue #50): by either account, and by the type.
      Future<void> filterBy(String account) async {
        await tester.tap(find.byKey(const ValueKey('history-filters')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reset'));
        await tester.pump();
        await tester.tap(find.text('Accounts'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(account));
        await tester.pump();
        await tester.tap(find.text('Show transactions'));
        await tester.pumpAndSettle();
      }

      await filterBy('Test Savings');
      expect(find.text('Transfer: Test Wallet → Test Savings'), findsOneWidget);
      await filterBy('Test Wallet');
      expect(find.text('Transfer: Test Wallet → Test Savings'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('history-filters')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pump();
      await tester.tap(find.widgetWithText(ChoiceChip, 'Expense'));
      await tester.pump();
      await tester.tap(find.text('Show transactions'));
      await tester.pumpAndSettle();
      expect(find.text('Transfer: Test Wallet → Test Savings'), findsNothing);
    });
  });

  group('changing and deleting', () {
    uiTest('M7: tapping a transfer opens it as a transfer: no type switch, '
        'changing the amount replaces both entries on the server', (
      tester,
    ) async {
      final h = await openApp(tester);
      await h.env.entries.createTransferLocal(_draft());
      await h.sync.syncNow();
      await h.sync.refresh();
      await tester.pumpAndSettle();
      h.sure.requests.clear();
      await openHistory(tester);
      await tester.tap(find.text('Transfer: Test Wallet → Test Savings'));
      await tester.pumpAndSettle();
      expect(find.text('Edit transfer'), findsOneWidget);
      expect(find.text('Expense'), findsNothing);
      expect(
        find.textContaining('replaces both of its transactions'),
        findsOneWidget,
      );

      await typeAmount(tester, '60,00');
      await save(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(h.sure.patchCalls, isEmpty);
      expect(h.sure.deleteCalls, hasLength(2));
      expect(h.sure.createdBodies, hasLength(2));
      expect(
        h.sure.transactions.every((t) => t['amount_cents'] == 6000),
        isTrue,
      );
      await finish(tester);
    });

    uiTest('M7 step 3: swipe, confirm: both halves are gone on the server and '
        'the list', (tester) async {
      final h = await openApp(tester);
      await h.env.entries.createTransferLocal(_draft());
      await h.sync.syncNow();
      await h.sync.refresh();
      await tester.pumpAndSettle();
      h.sure.requests.clear();
      await openHistory(tester);

      await tester.drag(
        find.text('Transfer: Test Wallet → Test Savings'),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('Delete this transfer?'), findsOneWidget);
      expect(
        find.textContaining('Both transactions of the transfer are removed'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Deleted on Sure ✓'), findsOneWidget);
      expect(h.sure.transactions, isEmpty);
      await finish(tester);
      expect(find.text('Transfer: Test Wallet → Test Savings'), findsNothing);
    });

    uiTest('deleting from the edit form deletes the whole transfer', (
      tester,
    ) async {
      final h = await openApp(tester);
      await h.env.entries.createTransferLocal(_draft());
      await h.sync.syncNow();
      await h.sync.refresh();
      await tester.pumpAndSettle();
      await openHistory(tester);
      await tester.tap(find.text('Transfer: Test Wallet → Test Savings'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Delete'));
      await tester.pumpAndSettle();
      expect(find.text('Delete this transfer?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(h.sure.transactions, isEmpty);
      await finish(tester);
    });

    uiTest('a transfer that never left the phone: the wording says it is just '
        'removed', (tester) async {
      final h = await openApp(tester, offline: true);
      await h.env.entries.createTransferLocal(_draft());
      await tester.pumpAndSettle();
      await openHistory(tester);
      await tester.drag(
        find.text('Transfer: Test Wallet → Test Savings'),
        const Offset(-500, 0),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'It was never sent to Sure, so it is simply removed from this phone.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pumpAndSettle();
      expect(await h.env.entries.loadNotSynced(), isEmpty);
      expect(h.sure.deleteCalls, isEmpty);
    });

    uiTest('a transfer with one half left says so and can only be deleted', (
      tester,
    ) async {
      final h = await openApp(tester);
      final t = await h.env.entries.createTransferLocal(_draft());
      await h.sync.syncNow();
      h.sure.deleteOnWeb(
        (await h.env.entries.byId(t.into!.localId))!.serverId!,
      );
      await h.sync.syncNow(download: true);
      await tester.pumpAndSettle();
      await openHistory(tester);
      expect(find.text('Only half of a transfer'), findsOneWidget);
      await tester.tap(find.textContaining('Transfer: Test Wallet'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Only one of the two transactions'),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(h.sure.transactions, isEmpty);
      await finish(tester);
    });
  });

  group('found by the code review', () {
    uiTest('one half is on the server and the other still waits: the waiting '
        'list shows the whole transfer, not "?"', (tester) async {
      final h = await openApp(tester);
      h.sure.unwritableAccounts.add('a2'); // the in half cannot be sent
      await h.env.entries.createTransferLocal(_draft());
      await h.sync.syncNow();
      await tester.pumpAndSettle();
      await openWaitingList(tester);
      expect(find.text('Transfer: Test Wallet → Test Savings'), findsOneWidget);
      expect(find.textContaining('→ ?'), findsNothing);
      // Complete, so a tap opens the transfer, not the "only half" dialog.
      await tester.tap(find.text('Transfer: Test Wallet → Test Savings'));
      await tester.pumpAndSettle();
      expect(find.text('Edit transfer'), findsOneWidget);
    });

    uiTest('an account renamed on the server does not make an untouched '
        'transfer look changed: Save sends nothing', (tester) async {
      final h = await openApp(tester);
      await h.env.entries.createTransferLocal(_draft());
      await h.sync.syncNow();
      h.sure.setAccount('a2', 'Test Savings Renamed', cents: 5000);
      await h.controller.checkConnection(force: true);
      await h.sync.refresh();
      await tester.pumpAndSettle();
      h.sure.requests.clear();
      await openHistory(tester);
      expect(
        find.text('Transfer: Test Wallet → Test Savings Renamed'),
        findsOneWidget,
      );
      await tester.tap(
        find.text('Transfer: Test Wallet → Test Savings Renamed'),
      );
      await tester.pumpAndSettle();
      expect(find.text('Edit transfer'), findsOneWidget);
      await save(tester);
      expect(h.sure.deleteCalls, isEmpty);
      expect(h.sure.createCalls, isEmpty);
    });

    uiTest('a half that needs a decision while its partner is gone: "Edit…" '
        'does not open the form of an ordinary entry', (tester) async {
      final h = await openApp(tester);
      final t = await h.env.entries.createTransferLocal(_draft());
      await h.sync.syncNow();
      final out = (await h.env.entries.byId(t.out!.localId))!;
      final into = (await h.env.entries.byId(t.into!.localId))!;
      h.sure.deleteOnWeb(into.serverId!);
      await h.sync.syncNow(download: true);
      final server = ApiTransaction.fromJson(
        jsonDecode(jsonEncode(h.sure.transactionById(out.serverId!))),
        alreadyExisted: true,
      )!;
      await h.env.entries.markChangedOnServer(
        out.localId,
        EntryError.conflict,
        server,
      );
      await tester.pumpAndSettle();
      await openWaitingList(tester);
      await tester.tap(find.textContaining('Transfer: Test Wallet'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit…'));
      await tester.pumpAndSettle();
      expect(find.text('Only half of a transfer'), findsOneWidget);
      expect(find.text('Expense'), findsNothing);
      expect(find.text('Save'), findsNothing);
    });
  });

  group('resolving', () {
    uiTest('a half changed in the web app: the resolve screen has no "Keep '
        'server version" (it would make the two halves differ), and says it is '
        'half of a transfer', (tester) async {
      final h = await openApp(tester);
      final t = await h.env.entries.createTransferLocal(_draft());
      await h.sync.syncNow();
      final out = (await h.env.entries.byId(t.out!.localId))!;
      h.sure.editOnWeb(out.serverId!, cents: 9999);
      await h.env.entries.updateTransferLocal(t.groupId, _draft(cents: 6000));
      await h.sync.syncNow();
      await tester.pumpAndSettle();

      await openWaitingList(tester);
      await tester.tap(find.text('Transfer: Test Wallet → Test Savings'));
      await tester.pumpAndSettle();
      expect(find.textContaining('one half of a transfer'), findsOneWidget);
      expect(find.text('Keep phone version'), findsOneWidget);
      expect(find.text('Keep server version'), findsNothing);
      expect(find.text('Edit…'), findsOneWidget);
      // A transfer has no category line.
      expect(find.text('Category'), findsNothing);
    });
  });

  group('a small phone with the largest text', () {
    uiTest('the transfer form and the lists do not overflow', (tester) async {
      final h = await openApp(tester, size: const Size(320, 640), textScale: 2);
      await h.env.entries.createTransferLocal(
        _draft(note: 'A rather long description of a transfer'),
      );
      await h.sync.refresh();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'home');
      await openHistoryFromHome(tester);
      expect(tester.takeException(), isNull, reason: 'history');
      await tester.ensureVisible(find.textContaining('Transfer: Test Wallet'));
      await tester.pumpAndSettle();
      // At this size the title wraps into a tall column: tap its first line.
      await tester.tapAt(
        tester.getTopLeft(find.textContaining('Transfer: Test Wallet')) +
            const Offset(8, 8),
      );
      await tester.pumpAndSettle();
      expect(find.text('Edit transfer'), findsOneWidget);
      expect(tester.takeException(), isNull, reason: 'edit form');
    });
  });
}

TransferDraft _draft({int cents = 5000, String note = ''}) {
  final n = transferHalfNames(
    note: note,
    fromName: 'Test Wallet',
    toName: 'Test Savings',
  );
  return TransferDraft(
    fromAccountId: 'a1',
    toAccountId: 'a2',
    currency: 'EUR',
    amountCents: cents,
    date: '2026-11-13',
    outName: n.out,
    inName: n.into,
    typedNote: note.isEmpty ? null : note,
  );
}

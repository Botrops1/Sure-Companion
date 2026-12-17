// Issue #86 (interface review, part 1): the same rules on every screen. Widget
// tests with a fake server and invented data.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/app/sure_tokens.dart';
import 'package:sure_companion/app/theme.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/ui/widgets/bottom_actions.dart';
import 'package:sure_companion/ui/widgets/entry_row.dart';
import 'package:sure_companion/ui/widgets/section_heading.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';

AppHarness? _current;

void uiTest(String name, Future<void> Function(WidgetTester tester) body) {
  testWidgets(name, (tester) async {
    await body(tester);
    _current?.sync.appPaused();
    await finish(tester);
  });
}

void main() {
  late DateTime now;
  setUp(() => now = DateTime(2026, 11, 17, 9, 15));

  Future<AppHarness> openApp(
    WidgetTester tester, {
    bool offline = false,
  }) async {
    final h = await startedApp(
      tester,
      clock: () => now,
      offlineAtStart: offline,
      size: const Size(400, 1600),
    );
    _current = h;
    return h;
  }

  group('theme', () {
    test('text fields are outlined boxes and cards have no margin', () {
      for (final brightness in Brightness.values) {
        final theme = buildTheme(brightness);
        expect(theme.inputDecorationTheme.border, isA<OutlineInputBorder>());
        expect(theme.cardTheme.margin, EdgeInsets.zero);
        expect(theme.extension<AppColors>(), isNotNull);
      }
    });

    test('light expenses use the text colour, so a light/dark switch blends '
        'two real colours', () {
      final light = buildTheme(Brightness.light);
      expect(
        light.extension<AppColors>()!.expense,
        light.colorScheme.onSurface,
      );
      final mid = AppColors.dark.lerp(light.extension<AppColors>(), 0.5);
      expect(mid.expense.a, 1.0);
    });

    test('issue #101: amounts and buttons take Sure colours', () {
      expect(AppColors.dark.expense, SureTokens.dark.textPrimary);
      expect(AppColors.dark.income, SureTokens.dark.success);
      expect(AppColors.dark.transfer, SureTokens.dark.info);
      expect(AppColors.light.income, SureTokens.light.success);
      expect(AppColors.light.transfer, SureTokens.light.info);
      for (final (brightness, tokens) in [
        (Brightness.dark, SureTokens.dark),
        (Brightness.light, SureTokens.light),
      ]) {
        final theme = buildTheme(brightness);
        // No colour accent: the main buttons are Sure's near-black or white.
        expect(theme.colorScheme.primary, tokens.buttonPrimary);
        expect(theme.scaffoldBackgroundColor, tokens.surface);
        expect(theme.cardTheme.color, tokens.container);
        expect(theme.textTheme.bodyMedium?.fontFamily, 'Geist');
      }
    });
  });

  uiTest('U9: section headings on home are the shared heading, in Sure\'s '
      'secondary text colour (issue #101)', (tester) async {
    await openApp(tester);
    for (final text in ['Shortcuts', 'Accounts']) {
      expect(find.widgetWithText(SectionHeading, text), findsOneWidget);
    }
    final style = tester.widget<Text>(find.text('Accounts')).style;
    final context = tester.element(find.text('Accounts'));
    expect(style?.color, Theme.of(context).colorScheme.onSurfaceVariant);
  });

  uiTest('U14: no total line when one live account is left in a card', (
    tester,
  ) async {
    final h = await openApp(tester);
    expect(find.text('Total'), findsOneWidget, reason: 'two euro accounts');
    h.sure.removeAccount('a2');
    await h.controller.checkConnection(force: true);
    await tester.pumpAndSettle();
    expect(find.text('Test Savings'), findsOneWidget, reason: 'shown as gone');
    expect(find.text('Total'), findsNothing);
  });

  uiTest('U1: the Waiting list writes the date in the family format', (
    tester,
  ) async {
    final h = await openApp(tester, offline: true);
    await h.env.entries.createLocal(
      const EntryDraft(
        type: EntryType.expense,
        accountId: 'a1',
        currency: 'EUR',
        amountCents: 1250,
        date: '2026-11-16',
        categoryId: 'c-food',
        name: 'Test bread',
      ),
    );
    await tester.pumpAndSettle();
    await openWaitingList(tester);
    expect(find.textContaining('16.11.2026'), findsOneWidget);
    expect(find.textContaining('2026-11-16'), findsNothing);
    // U7: each card says what a tap does; no second hint under the list.
    expect(find.text('Tap to change or delete.'), findsOneWidget);
    expect(find.textContaining('Tap an entry to change it'), findsNothing);
  });

  uiTest('U4: Settings rows that open a page have an arrow, and the page '
      'has the title of its row', (tester) async {
    await openApp(tester);
    tester.view.physicalSize = const Size(800, 4000);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    for (final row in ['Server and key', 'Payment notifications', 'About']) {
      expect(
        find.descendant(
          of: find.widgetWithText(ListTile, row),
          matching: find.byIcon(Icons.chevron_right),
        ),
        findsOneWidget,
        reason: row,
      );
    }
    await tester.tap(find.text('Server and key'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.text('Server and key'),
      ),
      findsOneWidget,
    );
  });

  uiTest('U6: History has a sort icon that differs from the filter icon', (
    tester,
  ) async {
    await openApp(tester);
    await openHistoryFromHome(tester);
    expect(find.byIcon(Icons.swap_vert), findsOneWidget);
    expect(find.byIcon(Icons.filter_list), findsOneWidget);
    expect(find.byIcon(Icons.sort), findsNothing);
  });

  uiTest('U21: only one date choice is highlighted', (tester) async {
    await openApp(tester);
    await openForm(tester);
    bool selected(Finder chip) => tester.widget<ChoiceChip>(chip).selected;
    final todayChip = find.widgetWithText(ChoiceChip, 'Today');
    final dateChip = find.ancestor(
      of: find.byIcon(Icons.calendar_today),
      matching: find.byType(ChoiceChip),
    );
    expect(selected(todayChip), isTrue);
    expect(selected(dateChip), isFalse);
    await tester.tap(find.widgetWithText(ChoiceChip, 'Yesterday'));
    await tester.pumpAndSettle();
    expect(selected(todayChip), isFalse);
    expect(selected(dateChip), isFalse);
  });

  uiTest('U20 (issue #87): Settings shows short lines; the full text is '
      'behind the ⓘ', (tester) async {
    await openApp(tester);
    tester.view.physicalSize = const Size(800, 4000);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    expect(
      find.text('Fingerprint or screen lock when the app opens.'),
      findsOneWidget,
    );
    expect(find.textContaining('screenshots are blocked'), findsNothing);
    await tester.tap(find.byTooltip('More about App lock'));
    await tester.pumpAndSettle();
    expect(find.textContaining('screenshots are blocked'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    expect(find.textContaining('screenshots are blocked'), findsNothing);
  });

  uiTest('U20 (issue #87): a new transfer shows one short line and the '
      'full explanation behind the ⓘ', (tester) async {
    await openApp(tester);
    await openForm(tester);
    await tester.tap(find.text('Transfer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('budgets and reports'), findsNothing);
    await tester.tap(find.byTooltip('More about Transfer'));
    await tester.pumpAndSettle();
    expect(find.textContaining('budgets and reports'), findsOneWidget);
  });

  uiTest('U12 (issue #87): while all is well the status line is short; '
      'another day shows only the date', (tester) async {
    await openApp(tester);
    expect(find.text('Online · 9:15 AM'), findsOneWidget);
    now = DateTime(2026, 11, 18, 8, 0);
    await tester.tap(find.byKey(const Key('status-line')));
    await tester.pumpAndSettle();
    expect(find.text('Online · 17.11.2026'), findsOneWidget);
  });

  uiTest('U8 (issue #87): Save stays in reach with the keyboard open', (
    tester,
  ) async {
    await openApp(tester);
    await openForm(tester);
    // A keyboard that takes half of a small screen.
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 320);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, 'Save');
    expect(save.hitTestable(), findsOneWidget);
    expect(tester.getBottomLeft(save).dy, lessThanOrEqualTo(640 - 320));
    expect(find.text('Save as draft').hitTestable(), findsOneWidget);
  });

  uiTest('U7/U24 (issue #87): a waiting entry is the same row with a clock '
      'badge in History and in Waiting', (tester) async {
    final h = await openApp(tester, offline: true);
    await h.env.entries.createLocal(
      const EntryDraft(
        type: EntryType.expense,
        accountId: 'a1',
        currency: 'EUR',
        amountCents: 1250,
        date: '2026-11-16',
        categoryId: 'c-food',
        name: 'Test bread',
      ),
    );
    await tester.pumpAndSettle();
    final row = find.ancestor(
      of: find.text('Test bread'),
      matching: find.byType(EntryRow),
    );

    await openHistoryFromHome(tester);
    expect(row, findsOneWidget);
    final inHistory = tester.widget<EntryRow>(row);
    expect(
      find.descendant(
        of: row,
        matching: find.byKey(const ValueKey('entry-badge-waiting')),
      ),
      findsOneWidget,
    );
    await tester.pageBack();
    await tester.pumpAndSettle();

    await openWaitingList(tester);
    expect(row, findsOneWidget);
    final inWaiting = tester.widget<EntryRow>(row);
    expect(inWaiting.amount, inHistory.amount);
    expect(inWaiting.amountColor, inHistory.amountColor);
    expect(inWaiting.badge, EntryBadge.waiting);
  });

  testWidgets('a message of the pinned bar is shown above its buttons', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WithBottomActions(
            content: ListView(children: const [SizedBox(height: 3000)]),
            actions: BottomActions(
              message: const Text('Could not save'),
              primary: FilledButton(
                onPressed: () {},
                child: const Text('Save'),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Could not save').hitTestable(), findsOneWidget);
    expect(
      tester.getBottomLeft(find.text('Could not save')).dy,
      lessThan(tester.getTopLeft(find.text('Save')).dy),
    );
  });

  uiTest('U24 (review): at the largest text sizes the waiting time is '
      'written out and counts up', (tester) async {
    final h = await startedApp(
      tester,
      clock: () => now,
      offlineAtStart: true,
      size: const Size(400, 1600),
      textScale: 1.6,
    );
    _current = h;
    await h.env.entries.createLocal(
      const EntryDraft(
        type: EntryType.expense,
        accountId: 'a1',
        currency: 'EUR',
        amountCents: 1250,
        date: '2026-11-16',
        categoryId: 'c-food',
        name: 'Test bread',
      ),
    );
    await tester.pumpAndSettle();
    await openHistoryFromHome(tester);
    expect(find.text('Waiting · unsynced for less than 1 min'), findsOneWidget);
    now = now.add(const Duration(minutes: 5));
    await tester.pump(const Duration(seconds: 31));
    expect(find.text('Waiting · unsynced for less than 1 min'), findsNothing);
    expect(find.textContaining('Waiting · unsynced for 5'), findsOneWidget);
  });

  uiTest('issue #88: Home shows the last 4 entries of the accounts listed '
      'there; "See all" opens the history with no filter', (tester) async {
    final h = await openApp(tester);
    Future<void> add(String name, String date, String account) =>
        h.env.entries.createLocal(
          EntryDraft(
            type: EntryType.expense,
            accountId: account,
            currency: 'EUR',
            amountCents: 100,
            date: date,
            categoryId: 'c-food',
            name: name,
          ),
        );
    await add('One', '2026-11-10', 'a1');
    await add('Two', '2026-11-11', 'a1');
    await add('Three', '2026-11-12', 'a2');
    await add('Four', '2026-11-13', 'a1');
    await add('Five', '2026-11-14', 'a1');
    await tester.pumpAndSettle();
    final recent = find
        .ancestor(
          of: find.byKey(const Key('home-see-all')),
          matching: find.byType(Column),
        )
        .first;
    bool shown(String name) => find
        .descendant(of: recent, matching: find.text(name))
        .evaluate()
        .isNotEmpty;
    expect(['Five', 'Four', 'Three', 'Two'].every(shown), isTrue);
    expect(shown('One'), isFalse, reason: 'only four');

    // Test Savings off the home screen: its entry is not among the recent.
    await h.env.accounts.setShowOnHome('a2', false);
    await tester.pumpAndSettle();
    expect(shown('Three'), isFalse);
    expect(shown('One'), isTrue);

    // "See all": the history with every account, nothing filtered.
    await openHistoryFromHome(tester);
    expect(find.text('Three'), findsOneWidget);
    expect(find.text('One'), findsOneWidget);
  });

  uiTest('issue #88: "+ New transaction" has its text at the top and only "+" '
      'once Home is scrolled', (tester) async {
    await openApp(tester);
    tester.view.physicalSize = const Size(400, 500);
    tester.view.devicePixelRatio = 1;
    await tester.pumpAndSettle();
    bool extended() => tester
        .widget<FloatingActionButton>(find.byType(FloatingActionButton))
        .isExtended;
    expect(extended(), isTrue);
    expect(find.text('New transaction'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(extended(), isFalse);
    await tester.drag(find.byType(ListView).first, const Offset(0, 400));
    await tester.pumpAndSettle();
    expect(extended(), isTrue);
  });
}

// The second design review (decision Q39): one wording and one behaviour on
// every screen. Widget tests with a fake server and invented data.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/app/theme.dart';
import 'package:sure_companion/domain/draft.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/l10n/app_localizations.dart';
import 'package:sure_companion/ui/api_key_screen.dart';
import 'package:sure_companion/ui/sign_in_screen.dart';
import 'package:sure_companion/ui/widgets/leave_guard.dart';
import 'package:sure_companion/ui/widgets/page_padding.dart';
import 'package:sure_companion/ui/widgets/type_tabs.dart';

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

void main() {
  late DateTime now;
  setUp(() => now = DateTime(2026, 11, 17, 9, 15));

  Future<AppHarness> openApp(
    WidgetTester tester, {
    bool offline = false,
    bool chooseAccounts = true,
    FakeSure? sure,
  }) async {
    final h = await startedApp(
      tester,
      sure: sure,
      clock: () => now,
      offlineAtStart: offline,
      chooseAccounts: chooseAccounts,
      size: const Size(400, 1600),
    );
    _current = h;
    return h;
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> systemBack(WidgetTester tester) async {
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
  }

  group('colours', () {
    double contrast(Color a, Color b) {
      final x = a.computeLuminance() + 0.05;
      final y = b.computeLuminance() + 0.05;
      return x > y ? x / y : y / x;
    }

    for (final brightness in Brightness.values) {
      test('${brightness.name}: a switch that is off can be seen', () {
        final theme = buildTheme(brightness);
        final thumb = theme.switchTheme.thumbColor!.resolve({})!;
        expect(contrast(thumb, theme.colorScheme.surface), greaterThan(3));
      });

      test('${brightness.name}: a chosen chip differs from the page', () {
        final scheme = buildTheme(brightness).colorScheme;
        expect(scheme.secondaryContainer, isNot(scheme.surface));
      });
    }
  });

  testWidgets('a scrolling page keeps clear of the Android button bar', (
    tester,
  ) async {
    late EdgeInsets padding;
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(padding: EdgeInsets.only(bottom: 48)),
        child: Builder(
          builder: (context) {
            padding = pagePadding(context, const EdgeInsets.all(16));
            return const SizedBox();
          },
        ),
      ),
    );
    expect(padding, const EdgeInsets.fromLTRB(16, 16, 16, 64));
  });

  group('leaving a form', () {
    uiTest('an untouched form closes at once', (tester) async {
      await openApp(tester);
      await openForm(tester);
      await systemBack(tester);
      expect(find.byType(LeaveGuard), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
    });

    uiTest('typed text: Back asks; "Keep editing" keeps it, "Discard" leaves '
        'and saves nothing', (tester) async {
      final h = await openApp(tester);
      await openForm(tester);
      await typeAmount(tester, '12,50');
      await systemBack(tester);
      expect(find.text('Discard your changes?'), findsOneWidget);
      await tapText(tester, 'Keep editing');
      expect(find.text('12,50'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      await tapText(tester, 'Discard');
      expect(find.byType(LeaveGuard), findsNothing);
      expect(h.entries.notSynced, isEmpty);
      expect(h.entries.history, isEmpty);
      expect(h.sure.createCalls, isEmpty);
    });

    uiTest('a changed choice counts too, and changing it back does not', (
      tester,
    ) async {
      await openApp(tester);
      await openForm(tester);
      await tapText(tester, 'Income');
      await systemBack(tester);
      expect(find.text('Discard your changes?'), findsOneWidget);
      await tapText(tester, 'Keep editing');
      await tapText(tester, 'Expense');
      await systemBack(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(LeaveGuard), findsNothing);
    });

    uiTest('saving closes the form without a question', (tester) async {
      final h = await openApp(tester);
      await openForm(tester);
      await typeAmount(tester, '12,50');
      await pickCategory(tester, 'Food');
      await save(tester);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(LeaveGuard), findsNothing);
      expect(h.sure.createCalls, hasLength(1));
    });

    uiTest('the shortcut editor asks as well', (tester) async {
      await openApp(tester);
      await tapText(tester, 'Create a shortcut');
      await tapText(tester, 'New shortcut');
      await tester.enterText(find.byType(TextField).first, 'Lunch');
      await tester.pump();
      await systemBack(tester);
      expect(find.text('Discard your changes?'), findsOneWidget);
      await tapText(tester, 'Discard');
      expect(find.byType(LeaveGuard), findsNothing);
    });
  });

  group('the small line', () {
    uiTest('an entry without a category reads "Uncategorized", not "Unknown '
        'category"', (tester) async {
      final sure = serverWithAccountsAndCategories()
        ..addWebTransaction(
          accountId: 'a1',
          date: '2026-11-16',
          cents: 1500,
          name: 'Test payment',
        );
      final h = await openApp(tester, sure: sure);
      await h.sync.refresh();
      await tester.pumpAndSettle();
      await openHistoryFromHome(tester);
      expect(find.text('Test payment'), findsOneWidget);
      expect(find.textContaining('Uncategorized'), findsOneWidget);
      expect(find.textContaining('Unknown category'), findsNothing);
    });

    uiTest('a draft shows its account and category, and a minus for an '
        'expense', (tester) async {
      final h = await openApp(tester);
      await h.env.drafts.create(
        const DraftContent(
          type: EntryType.expense,
          date: '2026-11-16',
          accountId: 'a1',
          categoryId: 'c-food',
          amountCents: 1250,
          currency: 'EUR',
          note: 'Test lunch',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Test lunch'), findsOneWidget);
      expect(find.textContaining(' · Test Wallet · Food'), findsOneWidget);
      expect(find.text('-12,50$nbsp€'), findsOneWidget);
    });
  });

  uiTest('first run: the empty card has the button, once', (tester) async {
    await openApp(tester, chooseAccounts: false);
    expect(find.text('No accounts chosen yet'), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, 'Choose accounts'),
      findsOneWidget,
    );
    expect(find.text('Choose accounts'), findsOneWidget);
  });

  testWidgets('large text: the type buttons keep each word on one line', (
    tester,
  ) async {
    await tester.pumpWidget(
      harnessApp(
        TypeTabs(selected: EntryType.expense, onChanged: (_) {}),
        textScale: 2,
      ),
    );
    for (final word in ['Expense', 'Income', 'Transfer']) {
      final text = tester.widget<Text>(find.text(word));
      expect(text.maxLines, 1);
    }
    expect(find.byIcon(Icons.check), findsNothing);
    expect(tester.takeException(), isNull);
  });

  group('a server that refuses the login', () {
    uiTest('an API key: says key and opens the key screen', (tester) async {
      final h = await openApp(tester);
      h.sure.validKeys.clear();
      await h.controller.checkConnection(force: true);
      await tester.pumpAndSettle();
      expect(find.text('Key problem'), findsOneWidget);
      await ensureStatusCardOpen(tester);
      await tapText(tester, 'Enter a new key');
      expect(find.byType(ApiKeyScreen), findsOneWidget);
      expect(find.byType(SignInScreen), findsNothing);
    });
  });

  uiTest('signed in with email and password: says login and opens the '
      'sign-in screen', (tester) async {
    final h = await openApp(tester);
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tapText(tester, 'Server and key');
    await tapText(tester, 'Replace key');
    await tapText(tester, 'Sign in with email and password instead');
    await tester.enterText(
      find.widgetWithText(TextField, 'Email'),
      h.sure.loginEmail,
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Password'),
      h.sure.loginPassword,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Sign in'));
    await tester.pumpAndSettle();
    expect(h.controller.usesLogin, isTrue);
    await systemBack(tester);
    expect(find.text('Server and login'), findsOneWidget);
    await systemBack(tester);

    // The server ends the login.
    h.sure
      ..validKeys.clear()
      ..validTokens.clear()
      ..validRefreshTokens.clear();
    await h.controller.checkConnection(force: true);
    await tester.pumpAndSettle();
    expect(find.text('Login problem'), findsOneWidget);
    await ensureStatusCardOpen(tester);
    expect(find.textContaining('key'), findsNothing);
    await tapText(tester, 'Sign in again');
    expect(find.byType(SignInScreen), findsOneWidget);
  });

  uiTest('the list of apps cannot be read: says so', (tester) async {
    final h = await openApp(tester);
    h.env.notificationReader.failListApps = true;
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await scrollTo(tester, find.text('Payment notifications'));
    await tapText(tester, 'Payment notifications');
    await tapText(tester, 'Read payment notifications');
    await tapText(tester, 'Add an app');
    expect(find.textContaining('could not be read'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}

Widget harnessApp(Widget child, {required double textScale}) => MaterialApp(
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  theme: buildTheme(Brightness.light),
  home: MediaQuery(
    data: MediaQueryData(
      size: const Size(360, 800),
      textScaler: TextScaler.linear(textScale),
    ),
    child: Scaffold(
      body: Center(child: SizedBox(width: 328, child: child)),
    ),
  ),
);

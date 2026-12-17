// M9: accessibility. Flutter's own checks (tap target size, labels on tappable
// things, text contrast) on the screens an owner uses every day, and the
// largest text size on a small phone.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:sure_companion/domain/entry.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';

Future<void> expectAccessible(WidgetTester tester, String screen) async {
  await expectLater(
    tester,
    meetsGuideline(androidTapTargetGuideline),
    reason: '$screen: tap targets at least 48 x 48 dp',
  );
  await expectLater(
    tester,
    meetsGuideline(labeledTapTargetGuideline),
    reason: '$screen: every tappable thing has a label',
  );
  await expectLater(
    tester,
    meetsGuideline(textContrastGuideline),
    reason: '$screen: text contrast',
  );
}

/// Taps [text], scrolling the screen first when it is below the fold (a small
/// phone with large text shows only a part of each screen).
Future<void> tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      150,
      scrollable: find.byType(Scrollable).first,
    );
  }
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  group('guidelines on the main screens (dark theme, normal text)', () {
    testWidgets('home', (tester) async {
      final semantics = tester.ensureSemantics();
      final harness = await startedApp(tester);
      await expectAccessible(tester, 'home');
      harness.sync.appPaused();
      semantics.dispose();
    });

    testWidgets('settings', (tester) async {
      final semantics = tester.ensureSemantics();
      await startedApp(tester);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await expectAccessible(tester, 'settings');
      semantics.dispose();
    });

    testWidgets('lock screen', (tester) async {
      final semantics = tester.ensureSemantics();
      final harness = await startedApp(tester);
      await harness.env.preferences.setAppLockEnabled(true);
      await harness.lock.load();
      harness.lock.appPaused();
      await tester.pumpAndSettle();
      expect(find.text('Sure Companion is locked'), findsOneWidget);
      await expectAccessible(tester, 'lock screen');
      semantics.dispose();
    });

    testWidgets('entry form', (tester) async {
      final semantics = tester.ensureSemantics();
      await startedApp(tester);
      await openForm(tester);
      await expectAccessible(tester, 'entry form');
      semantics.dispose();
    });
  });

  /// One screen after another, reached the way the owner reaches it.
  final Map<String, Future<void> Function(WidgetTester)> screens = {
    'history': (tester) async {
      await tapText(tester, 'See all');
    },
    'waiting list': (tester) async {
      await openWaitingList(tester);
    },
    'shortcuts': (tester) async {
      await tapText(tester, 'Manage');
    },
    'new shortcut': (tester) async {
      await tapText(tester, 'Manage');
      await tapText(tester, 'New shortcut');
    },
    'account chooser': (tester) async {
      await tapText(tester, 'Choose accounts');
    },
    'category picker': (tester) async {
      await openForm(tester);
      await tapText(tester, 'Choose a category');
    },
    'about': (tester) async {
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tapText(tester, 'About');
    },
    'server and key': (tester) async {
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Server and key');
    },
    // Issue #106: the card on home opens the monthly stats.
    'monthly stats': (tester) async {
      await tapText(tester, 'Expenses');
    },
    // Issue #15: "Server and key" -> "Replace key" -> the sign-in screen.
    'sign in with email and password': (tester) async {
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      await tapText(tester, 'Server and key');
      await tapText(tester, 'Replace key');
      await tapText(tester, 'Sign in with email and password instead');
    },
  };

  /// A home screen with something waiting, so the waiting list exists.
  Future<AppHarness> appWithWaitingEntry(
    WidgetTester tester, {
    Size size = const Size(400, 1200),
    double textScale = 1,
  }) async {
    final harness = await startedApp(
      tester,
      size: size,
      textScale: textScale,
      offlineAtStart: true,
    );
    await harness.entries.save(
      const EntryDraft(
        type: EntryType.expense,
        accountId: 'a1',
        currency: 'EUR',
        amountCents: 1250,
        date: '2026-11-13',
        categoryId: 'c-food',
        name: 'Bread',
      ),
    );
    await tester.pumpAndSettle();
    return harness;
  }

  group('guidelines on the other screens', () {
    for (final entry in screens.entries) {
      testWidgets(entry.key, (tester) async {
        final semantics = tester.ensureSemantics();
        final harness = await appWithWaitingEntry(tester);
        await entry.value(tester);
        await expectAccessible(tester, entry.key);
        harness.sync.appPaused();
        await finish(tester);
        semantics.dispose();
      });
    }
  });

  group('the largest text size on a small phone (360 x 640, 2x text)', () {
    for (final entry in screens.entries) {
      testWidgets(entry.key, (tester) async {
        final harness = await appWithWaitingEntry(
          tester,
          size: const Size(360, 640),
          textScale: 2,
        );
        expect(tester.takeException(), isNull, reason: 'home');
        await entry.value(tester);
        expect(tester.takeException(), isNull, reason: entry.key);
        harness.sync.appPaused();
        await finish(tester);
      });
    }

    testWidgets('settings, with its dialogs', (tester) async {
      final harness = await appWithWaitingEntry(
        tester,
        size: const Size(360, 640),
        textScale: 2,
      );
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'settings');
      for (final item in [
        'Number format',
        'Category order',
        'Copy diagnostics',
      ]) {
        // Back to the top first: the list only scrolls down in this test.
        await tester.fling(
          find.byType(Scrollable).first,
          const Offset(0, 1500),
          3000,
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.text(item),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.text(item));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: item);
        // Close the dialog: tap outside it.
        await tester.tapAt(const Offset(2, 2));
        await tester.pumpAndSettle();
      }
      harness.sync.appPaused();
      await finish(tester);
    });

    testWidgets('lock screen', (tester) async {
      final harness = await appWithWaitingEntry(
        tester,
        size: const Size(360, 640),
        textScale: 2,
      );
      await harness.env.preferences.setAppLockEnabled(true);
      await harness.lock.load();
      harness.lock.appPaused();
      await tester.pumpAndSettle();
      expect(find.text('Sure Companion is locked'), findsOneWidget);
      expect(tester.takeException(), isNull);
      harness.sync.appPaused();
      await finish(tester);
    });
  });

  testWidgets('an account is read as one thing: name, balance, what to do', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    final harness = await startedApp(tester);
    // One element holds the name AND the balance (not two things to swipe
    // through), and says what a tap does.
    final element = find.bySemanticsLabel(
      RegExp(r'Test Wallet.*1\.234,56', dotAll: true),
    );
    expect(element, findsOneWidget);
    expect(
      tester.getSemantics(element).hint,
      contains('New transaction for Test Wallet'),
    );
    harness.sync.appPaused();
    semantics.dispose();
  });
}

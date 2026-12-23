// Makes the README screenshots (docs/screenshots/*.png).
//
// It runs the real screens on a fake Sure server with invented data ("Test
// Wallet", 12,50 €), so no real account or amount is ever on a picture. It is
// not part of `flutter test` (which only looks in test/). Run it by hand:
//
//   flutter test tool/screenshots/screenshots_test.dart
//
// The pictures use the app's Geist font, Roboto from the Flutter SDK and the
// icon fonts of the packages, loaded below, because a test would otherwise
// draw empty boxes.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/draft.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/shortcut.dart';

import '../../test/support/app_harness.dart';
import '../../test/support/entry_steps.dart';
import '../../test/support/fake_sure.dart';

const _phone = Size(400, 860);
const _outDir = 'docs/screenshots';

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final path in paths) {
    final bytes = File(path).readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

Future<void> _loadFonts() async {
  final flutterRoot = Platform.environment['FLUTTER_ROOT']!;
  final pubCache =
      Platform.environment['PUB_CACHE'] ??
      '${Platform.environment['HOME']}/.pub-cache';
  const fontDir = 'engine/src/flutter/txt/third_party/fonts';
  await _loadFont('Roboto', [
    '$flutterRoot/$fontDir/Roboto-Regular.ttf',
    '$flutterRoot/$fontDir/Roboto-Medium.ttf',
  ]);
  // The app's font since issue #101, bundled in assets/fonts/.
  await _loadFont('Geist', [
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold'])
      'assets/fonts/Geist-$w.ttf',
  ]);
  await _loadFont('MaterialIcons', [
    '$flutterRoot/bin/cache/dart-sdk/bin/resources/devtools/assets/fonts/'
        'MaterialIcons-Regular.otf',
  ]);
  final dir = Directory('$pubCache/hosted/pub.dev')
      .listSync()
      .whereType<Directory>()
      .firstWhere((d) => d.path.contains('lucide_icons_flutter-'));
  await _loadFont('packages/lucide_icons_flutter/Lucide', [
    '${dir.path}/assets/lucide.ttf',
  ]);
}

/// Back from a form with something typed in it: the app asks first (Q39).
Future<void> _leaveForm(WidgetTester tester) async {
  await tester.pageBack();
  await tester.pumpAndSettle();
  await tester.tap(find.text('Discard'));
  await tester.pumpAndSettle();
}

/// [wholeScreen] for two pages side by side, which have no boundary of their
/// own around both.
Future<void> _shot(
  WidgetTester tester,
  String name, {
  bool wholeScreen = false,
}) async {
  await tester.pumpAndSettle();
  await tester.runAsync(() async {
    final ui.Image image;
    if (wholeScreen) {
      // The view's layer is in physical pixels (2 per dp in these tests).
      final view = tester.binding.renderViews.first;
      image = await (view.debugLayer! as OffsetLayer).toImage(
        view.paintBounds,
        pixelRatio: 2.5 / 2,
      );
    } else {
      image = await tester
          .renderObject<RenderRepaintBoundary>(
            find.byType(RepaintBoundary).first,
          )
          .toImage(pixelRatio: 2.5);
    }
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    Directory(_outDir).createSync(recursive: true);
    File('$_outDir/$name.png').writeAsBytesSync(data!.buffer.asUint8List());
  });
}

FakeSure _server() => FakeSure()
  ..upHosts.add('sure.example.ts.net')
  ..setAccount('a1', 'Test Wallet', cents: 123456)
  ..setAccount('a2', 'Test Savings', cents: 850000)
  ..setAccount('a3', 'Test Dollars', cents: 70000, currency: 'USD')
  ..setCategory('c-food', 'Groceries', color: '#4da568', icon: 'shopping-cart')
  ..setCategory('c-eat', 'Eating out', color: '#e99537', icon: 'utensils')
  ..setCategory('c-bus', 'Transport', color: '#6471eb', icon: 'bus')
  ..setCategory('c-fun', 'Fun', color: '#c44fe9', icon: 'gamepad-2')
  ..setCategory('c-pay', 'Salary', color: '#4da568', icon: 'banknote')
  ..setTag('t-trip', 'Trip')
  ..setMerchant('m-bakery', 'Test Bakery')
  ..setMerchant('m-shop', 'Test Shop');

EntryDraft _entry(
  String date,
  int cents,
  String category,
  String name, {
  String account = 'a1',
  EntryType type = EntryType.expense,
}) => EntryDraft(
  type: type,
  accountId: account,
  currency: 'EUR',
  amountCents: cents,
  date: date,
  categoryId: category,
  name: name,
);

void main() {
  late DateTime now;
  setUp(() => now = DateTime(2026, 11, 17, 9, 15));

  Future<AppHarness> openApp(
    WidgetTester tester, {
    bool offline = false,
    Size size = _phone,
    Brightness phone = Brightness.dark,
  }) async {
    final h = await startedApp(
      tester,
      sure: _server(),
      clock: () => now,
      size: size,
      phone: phone,
    );
    await h.env.accounts.setSelected('a3', true);
    // Entries that are already on the server.
    for (final d in [
      _entry(
        '2026-11-10',
        250000,
        'c-pay',
        'Salary',
        type: EntryType.income,
        account: 'a2',
      ),
      _entry('2026-11-17', 450, 'c-eat', 'Coffee'),
      _entry('2026-11-16', 3820, 'c-food', 'Weekly shopping'),
      _entry('2026-11-16', 280, 'c-bus', 'Bus ticket'),
      _entry('2026-11-14', 1999, 'c-fun', 'Cinema'),
    ]) {
      now = now.add(const Duration(seconds: 1));
      await h.env.entries.createLocal(d);
      await h.sync.syncNow();
    }
    await h.env.shortcuts.create(
      const ShortcutDraft(
        label: 'Bakery',
        type: EntryType.expense,
        accountId: 'a1',
        categoryId: 'c-food',
        merchantId: 'm-bakery',
      ),
    );
    await h.env.shortcuts.create(
      const ShortcutDraft(
        label: 'Coffee',
        type: EntryType.expense,
        accountId: 'a1',
        categoryId: 'c-eat',
        amountCents: 450,
        currency: 'EUR',
      ),
    );
    await h.env.shortcuts.create(
      const ShortcutDraft(
        label: 'Bus',
        type: EntryType.expense,
        accountId: 'a1',
        categoryId: 'c-bus',
        amountCents: 280,
        currency: 'EUR',
      ),
    );
    if (offline) {
      h.sure.upHosts.clear();
      await h.controller.checkConnection(force: true);
    }
    await tester.pumpAndSettle();
    return h;
  }

  testWidgets('screenshots', (tester) async {
    await _loadFonts();
    // Tests draw shadows as solid black outlines unless told otherwise.
    // Set back at the end: the test framework checks it before tear-down.
    debugDisableShadows = false;
    // No "debug" ribbon across the corner of the two-page picture.
    WidgetsApp.debugAllowBannerOverride = false;

    // 1. Home, online.
    var h = await openApp(tester);
    await _shot(tester, 'home');

    // Monthly stats: the rings and the category list.
    await tester.tap(find.byKey(const Key('stats-card')));
    await tester.pumpAndSettle();
    await _shot(tester, 'stats');
    await tester.pageBack();
    await tester.pumpAndSettle();

    // 2. The entry form, filled in.
    await openForm(tester);
    await typeAmount(tester, '12,50');
    await pickCategory(tester, 'Groceries');
    await _shot(tester, 'new-entry');
    await _leaveForm(tester);
    await tester.pumpAndSettle();

    // 3. History.
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    await _shot(tester, 'history');
    await tester.pageBack();
    await tester.pumpAndSettle();
    h.sync.appPaused();
    await finish(tester);

    // 4. Offline: an entry saved without a connection waits on the phone.
    h = await openApp(tester, offline: true, size: const Size(400, 1000));
    await h.env.entries.createLocal(
      _entry('2026-11-17', 1250, 'c-food', 'Bread'),
    );
    await tester.pumpAndSettle();
    await _shot(tester, 'offline');
    h.sync.appPaused();
    await finish(tester);

    // 5. A light phone, with two drafts on the home screen (one from a
    // payment notification would look the same).
    h = await openApp(
      tester,
      phone: Brightness.light,
      size: const Size(400, 1000),
    );
    await h.env.drafts.create(
      const DraftContent(
        type: EntryType.expense,
        date: '2026-11-15',
        accountId: 'a1',
        amountCents: 2340,
        currency: 'EUR',
        merchantId: 'm-shop',
      ),
    );
    await h.env.drafts.create(
      const DraftContent(
        type: EntryType.expense,
        date: '2026-11-16',
        note: 'Parking',
      ),
    );
    await tester.pumpAndSettle();
    await _shot(tester, 'home-light');

    // 6. One purchase split between two categories.
    await openForm(tester);
    await typeAmount(tester, '64,90');
    await tester.tap(find.byKey(const ValueKey('split-button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('split-amount-0')),
      '42,40',
    );
    await tester.pump();
    for (final (row, label) in [(0, 'Groceries'), (1, 'Fun')]) {
      await tester.tap(find.byKey(ValueKey('split-category-$row')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
      await tester.pumpAndSettle();
    }
    await _shot(tester, 'split');
    await _leaveForm(tester);
    await tester.pumpAndSettle();
    h.sync.appPaused();
    await finish(tester);

    // 7. An unfolded foldable or a tablet: two pages side by side.
    h = await openApp(tester, size: const Size(860, 900));
    await tester.tap(find.text('See all'));
    await tester.pumpAndSettle();
    await _shot(tester, 'two-pages', wholeScreen: true);
    h.sync.appPaused();
    await finish(tester);
    debugDisableShadows = true;
    WidgetsApp.debugAllowBannerOverride = true;
  });
}

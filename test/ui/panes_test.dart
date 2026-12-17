import 'dart:ui' show DisplayFeature, DisplayFeatureState, DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/l10n/app_localizations.dart';
import 'package:sure_companion/ui/panes.dart';

/// Issue #102: two halves on a wide screen. A small stand-in app with the same
/// shell as the real one (observer + scope above the Navigator, home in a
/// [PaneFrame]) and plain pages, so only the pane logic is tested here.

class _Page extends StatelessWidget {
  const _Page(this.name, {this.next});

  final String name;
  final String? next;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('title-$name')),
      body: Column(
        children: [
          Text('body-$name'),
          TextField(key: Key('field-$name')),
          if (next != null)
            TextButton(
              key: Key('open-from-$name'),
              onPressed: () => openPane<void>(context, _Page(next!)),
              child: Text('open $next'),
            ),
        ],
      ),
    );
  }
}

class _Home extends StatelessWidget {
  const _Home();

  @override
  Widget build(BuildContext context) {
    return PaneFrame(
      route: ModalRoute.of(context),
      right: PaneShiftSource(
        build: () => const _Page('list', next: 'item'),
        child: const _Page('list', next: 'item'),
      ),
      child: Scaffold(
        appBar: AppBar(title: const Text('title-home')),
        body: Column(
          children: [
            const Text('body-home'),
            TextButton(
              key: const Key('open-form'),
              onPressed: () => openPane<void>(
                context,
                const _Page('form', next: 'detail'),
                isEditor: true,
              ),
              child: const Text('open form'),
            ),
            TextButton(
              key: const Key('open-settings'),
              onPressed: () =>
                  openPane<void>(context, const _Page('settings', next: 'sub')),
              child: const Text('open settings'),
            ),
          ],
        ),
      ),
    );
  }
}

Future<PaneController> _pump(
  WidgetTester tester, {
  required Size size,
  List<DisplayFeature> features = const [],
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  tester.view.displayFeatures = features;
  addTearDown(tester.view.reset);
  final panes = PaneController();
  addTearDown(panes.dispose);
  await tester.pumpWidget(
    MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      navigatorObservers: [panes],
      builder: (context, child) => PaneScope(controller: panes, child: child!),
      onGenerateRoute: (settings) => PaneRoute<void>(
        settings: settings,
        panes: panes,
        builder: (_) => const _Home(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return panes;
}

const _phone = Size(400, 860);
const _unfolded = Size(860, 900);

Future<void> _resize(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  await tester.pumpAndSettle();
}

void main() {
  test('only a screen whose smallest side is 600 dp or more is split', () {
    expect(isTwoPaneSize(const Size(400, 860)), isFalse);
    // A phone held sideways stays one screen.
    expect(isTwoPaneSize(const Size(860, 400)), isFalse);
    expect(isTwoPaneSize(const Size(680, 840)), isTrue);
    expect(isTwoPaneSize(const Size(1200, 800)), isTrue);
  });

  testWidgets('phone: one page at a time, as before', (tester) async {
    await _pump(tester, size: _phone);
    expect(find.text('body-home'), findsOneWidget);
    expect(find.text('body-list'), findsNothing);
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    expect(find.text('body-settings'), findsOneWidget);
    expect(find.text('body-home'), findsNothing);
    expect(find.byType(BackButton), findsOneWidget);
  });

  testWidgets('wide: home on the left, the list on the right', (tester) async {
    await _pump(tester, size: _unfolded);
    expect(find.text('body-home'), findsOneWidget);
    expect(find.text('body-list'), findsOneWidget);
    expect(tester.getTopLeft(find.text('body-home')).dx, lessThan(430));
    expect(tester.getTopLeft(find.text('body-list')).dx, greaterThan(430));
  });

  testWidgets('wide: a page opened from home replaces the right half; one '
      'opened from the right moves the right page to the left', (tester) async {
    await _pump(tester, size: _unfolded);
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    expect(find.text('body-home'), findsOneWidget);
    expect(find.text('body-settings'), findsOneWidget);
    expect(find.text('body-list'), findsNothing);
    expect(tester.getTopLeft(find.text('body-settings')).dx, greaterThan(430));

    await tester.tap(find.byKey(const Key('open-from-settings')));
    await tester.pumpAndSettle();
    expect(find.text('body-home'), findsNothing);
    expect(tester.getTopLeft(find.text('body-settings')).dx, lessThan(430));
    expect(tester.getTopLeft(find.text('body-sub')).dx, greaterThan(430));
    // The left page has no back arrow (Back closes the right one).
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('title-settings'),
          matching: find.byType(AppBar),
        ),
        matching: find.byType(BackButton),
      ),
      findsNothing,
    );

    // Back: the left page returns to the right, home to the left.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('body-sub'), findsNothing);
    expect(find.text('body-home'), findsOneWidget);
    expect(tester.getTopLeft(find.text('body-settings')).dx, greaterThan(430));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('body-list'), findsOneWidget);
  });

  testWidgets('wide: the left half stays tappable', (tester) async {
    await _pump(tester, size: _unfolded);
    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open-form')));
    await tester.pumpAndSettle();
    // The form is an editor: replacing it asks first, but here the settings
    // page was replaced without a question.
    expect(find.text('body-settings'), findsNothing);
    expect(find.text('body-form'), findsOneWidget);
  });

  testWidgets('wide: a form on the right is only replaced after the user '
      'agrees', (tester) async {
    await _pump(tester, size: _unfolded);
    await tester.tap(find.byKey(const Key('open-form')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('field-form')), 'half typed');

    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text('Keep it'));
    await tester.pumpAndSettle();
    expect(find.text('half typed'), findsOneWidget);
    expect(find.text('body-settings'), findsNothing);

    await tester.tap(find.byKey(const Key('open-settings')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pane-leave-form')));
    await tester.pumpAndSettle();
    expect(find.text('body-form'), findsNothing);
    expect(find.text('body-settings'), findsOneWidget);
  });

  testWidgets('wide: an item opened from the list beside home moves the list '
      'to the left', (tester) async {
    await _pump(tester, size: _unfolded);
    await tester.tap(find.byKey(const Key('open-from-list')));
    await tester.pumpAndSettle();
    expect(find.text('body-home'), findsNothing);
    expect(tester.getTopLeft(find.text('body-list')).dx, lessThan(430));
    expect(tester.getTopLeft(find.text('body-item')).dx, greaterThan(430));

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('body-home'), findsOneWidget);
    expect(find.text('body-list'), findsOneWidget);
  });

  testWidgets('folding and unfolding keep what was typed', (tester) async {
    await _pump(tester, size: _unfolded);
    await tester.tap(find.byKey(const Key('open-form')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('field-form')), 'half typed');

    await _resize(tester, _phone);
    expect(find.text('body-home'), findsNothing);
    expect(find.text('half typed'), findsOneWidget);
    expect(find.byType(BackButton), findsOneWidget);

    await _resize(tester, _unfolded);
    expect(find.text('body-home'), findsOneWidget);
    expect(find.text('half typed'), findsOneWidget);

    await _resize(tester, _phone);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('body-home'), findsOneWidget);
    expect(find.text('body-form'), findsNothing);
  });

  testWidgets('the halves meet at the fold Android reports', (tester) async {
    await _pump(
      tester,
      size: _unfolded,
      features: const [
        DisplayFeature(
          bounds: Rect.fromLTWH(380, 0, 20, 900),
          type: DisplayFeatureType.hinge,
          state: DisplayFeatureState.postureFlat,
        ),
      ],
    );
    final home = tester.getRect(
      find.ancestor(
        of: find.text('body-home'),
        matching: find.byType(Scaffold),
      ),
    );
    final list = tester.getRect(
      find.ancestor(
        of: find.text('body-list'),
        matching: find.byType(Scaffold),
      ),
    );
    expect(home.left, 0);
    expect(home.right, 380);
    expect(list.left, 400);
    expect(list.right, 860);
  });

  test('a fold across the screen (tabletop) is not used as the split', () {
    const data = MediaQueryData(
      size: Size(860, 900),
      displayFeatures: [
        DisplayFeature(
          bounds: Rect.fromLTWH(0, 450, 860, 0),
          type: DisplayFeatureType.fold,
          state: DisplayFeatureState.postureHalfOpened,
        ),
      ],
    );
    expect(PaneSplit.of(data), const PaneSplit(leftWidth: 430, gap: 0));
  });
}

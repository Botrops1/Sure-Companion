// Decision Q40: the one settings screen of the home-screen widgets.

import 'dart:ui' as ui;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/widget_config.dart';
import 'package:sure_companion/security/widget_settings_host.dart';
import 'package:sure_companion/ui/widget_settings_screen.dart';

import '../support/fake_widget_settings_host.dart';

const _choices = WidgetChoices(
  known: true,
  shortcuts: [(id: 's1', label: 'Test Bread'), (id: 's2', label: 'Test Bus')],
  accounts: [
    (id: 'a1', name: 'Test Wallet', currency: 'EUR'),
    (id: 'a2', name: 'Test Savings', currency: 'EUR'),
    (id: 'a3', name: 'Test Dollars', currency: 'USD'),
  ],
);

void main() {
  Future<FakeWidgetSettingsHost> open(
    WidgetTester tester, {
    WidgetConfig config = const WidgetConfig(buttons: ['@add', '@drafts']),
    WidgetChoices choices = _choices,
    WidgetPreview? answer,
    double textScale = 1,
    Size size = const Size(400, 1400),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final host = FakeWidgetSettingsHost(
      WidgetSettingsData(choices: choices, config: config),
    )..answer = answer;
    await tester.pumpWidget(WidgetSettingsApp(host: host));
    await tester.pumpAndSettle();
    return host;
  }

  Future<void> tick(WidgetTester tester, String text) async {
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  bool ticked(WidgetTester tester, String text) => tester
      .widget<CheckboxListTile>(find.widgetWithText(CheckboxListTile, text))
      .value!;

  testWidgets('balances, New, Drafts and shortcuts can be mixed; what is '
      'ticked last comes last', (tester) async {
    final host = await open(tester);
    expect(ticked(tester, 'New transaction'), isTrue);
    expect(ticked(tester, 'Test Bread'), isFalse);

    await tick(tester, 'Test Savings');
    await tick(tester, 'Test Wallet');
    await tick(tester, 'Test Bus');
    await tick(tester, 'New transaction');
    await tick(tester, 'Save');

    expect(host.saved!.accounts, ['a2', 'a1']);
    expect(host.saved!.buttons, ['@drafts', 's2']);
    expect(host.saved!.total, isFalse);
    expect(host.saved!.names, isTrue);
  });

  testWidgets('dragging changes the order', (tester) async {
    final host = await open(
      tester,
      config: const WidgetConfig(buttons: ['@add', '@drafts', 's1']),
    );
    final handles = find.byIcon(Icons.drag_handle);
    expect(handles, findsNWidgets(3));
    final gesture = await tester.startGesture(tester.getCenter(handles.at(2)));
    await tester.pump(const Duration(milliseconds: 100));
    for (var i = 0; i < 8; i++) {
      await gesture.moveBy(const Offset(0, -20));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    await tick(tester, 'Save');
    expect(host.saved!.buttons, ['s1', '@add', '@drafts']);
  });

  testWidgets('one total only for two or more accounts in one currency', (
    tester,
  ) async {
    final host = await open(
      tester,
      config: const WidgetConfig(accounts: ['a1']),
    );
    expect(find.text('Show one total'), findsNothing);
    await tick(tester, 'Test Savings');
    await tick(tester, 'Show one total');
    expect(host.previews.last.total, isTrue);

    await tick(tester, 'Test Dollars');
    expect(find.text('Only for accounts in the same currency'), findsOneWidget);
    expect(host.previews.last.total, isFalse);
    await tick(tester, 'Save');
    expect(host.saved!.total, isFalse);
  });

  testWidgets('names can be switched off', (tester) async {
    final host = await open(tester);
    await tick(tester, 'Names under the buttons');
    await tick(tester, 'Save');
    expect(host.saved!.names, isFalse);
  });

  testWidgets('nothing chosen cannot be saved, and says why', (tester) async {
    final host = await open(
      tester,
      config: const WidgetConfig(buttons: ['@add']),
    );
    await tick(tester, 'New transaction');
    expect(find.text('Choose at least one balance or button.'), findsOneWidget);
    await tick(tester, 'Save');
    expect(host.saved, isNull);
  });

  testWidgets('the picture is shown at the size of the widget, with what does '
      'not fit', (tester) async {
    final picture = (await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 4, 4), Paint());
      final image = await recorder.endRecording().toImage(4, 4);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    }))!;
    WidgetPreview answer(int balances, int buttons, Uint8List picture) =>
        WidgetPreview(
          width: 160,
          height: 104,
          hiddenBalances: balances,
          hiddenButtons: buttons,
          picture: picture,
        );
    final host = await open(tester, answer: answer(0, 0, picture));
    expect(tester.getSize(find.byType(Image)), const Size(160, 104));
    expect(find.text("Everything fits at the widget's size."), findsOneWidget);

    host.answer = answer(1, 2, picture);
    await tick(tester, 'Test Bread');
    expect(find.textContaining('3 things do not fit'), findsOneWidget);
  });

  testWidgets('closing untouched just closes; with changes it asks first', (
    tester,
  ) async {
    final host = await open(tester);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(host.closed, 1);

    await tick(tester, 'Test Bread');
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(host.closed, 1, reason: 'it asks');
    await tick(tester, 'Discard');
    expect(host.closed, 2);
    expect(host.saved, isNull);
  });

  testWidgets('a save that failed says so and can be tried again', (
    tester,
  ) async {
    final host = await open(tester);
    host.failSave = true;
    await tick(tester, 'Save');
    expect(find.text('Could not save. Try again.'), findsOneWidget);
    host.failSave = false;
    await tick(tester, 'Save');
    expect(host.saved, isNotNull);
  });

  testWidgets('before the app wrote anything: says so, and still offers New '
      'and Drafts', (tester) async {
    await open(tester, choices: const WidgetChoices(known: false));
    expect(find.textContaining('Open Sure Companion once'), findsOneWidget);
    expect(find.text('New transaction'), findsOneWidget);
    expect(find.text('Drafts'), findsOneWidget);
  });

  testWidgets('with the app lock on it says that balances are not shown', (
    tester,
  ) async {
    await open(
      tester,
      choices: WidgetChoices(
        known: true,
        locked: true,
        accounts: _choices.accounts,
      ),
    );
    expect(find.textContaining('The app lock is on'), findsOneWidget);
  });

  testWidgets('fits a narrow screen with large text', (tester) async {
    await open(
      tester,
      config: const WidgetConfig(
        buttons: ['@add', '@drafts', 's1'],
        accounts: ['a1', 'a3'],
      ),
      textScale: 2,
      size: const Size(320, 2600),
    );
    expect(tester.takeException(), isNull);
  });
}

// Decision Q40: what a widget shows, as text for the Android side.

import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/widget_config.dart';
import 'package:sure_companion/domain/widget_snapshot.dart';

void main() {
  test('a choice survives being written and read', () {
    const config = WidgetConfig(
      buttons: ['@drafts', 's1', '@add'],
      accounts: ['a2', 'a1'],
      total: true,
      names: false,
    );
    final read = WidgetConfig.parse(config.toJson());
    expect(read.buttons, ['@drafts', 's1', '@add']);
    expect(read.accounts, ['a2', 'a1']);
    expect(read.total, isTrue);
    expect(read.names, isFalse);
  });

  test('broken text is an empty choice, not a crash', () {
    expect(WidgetConfig.parse('').isEmpty, isTrue);
    expect(WidgetConfig.parse('[1]').isEmpty, isTrue);
    expect(WidgetChoices.parse('{').known, isFalse);
    expect(WidgetChoices.parse(null).known, isFalse);
  });

  test('the settings read what the app writes for the widgets', () {
    const snapshot = WidgetSnapshot(
      locale: 'en',
      locked: true,
      shortcuts: [
        WidgetShortcut(
          id: 's1',
          label: 'Test Bread',
          tile: WidgetTileKind.plain,
          letter: 'T',
        ),
      ],
      accounts: [
        WidgetAccount(
          id: 'a1',
          name: 'Test Wallet',
          currency: 'EUR',
          digits: 2,
          balanceCents: null,
        ),
      ],
    );
    final choices = WidgetChoices.parse(snapshot.toJson());
    expect(choices.known, isTrue);
    expect(choices.locked, isTrue);
    expect(choices.shortcuts.single, (id: 's1', label: 'Test Bread'));
    expect(choices.accounts.single, (
      id: 'a1',
      name: 'Test Wallet',
      currency: 'EUR',
    ));
  });

  const choices = WidgetChoices(
    known: true,
    shortcuts: [(id: 's1', label: 'Test Bread')],
    accounts: [
      (id: 'a1', name: 'Test Wallet', currency: 'EUR'),
      (id: 'a2', name: 'Test Savings', currency: 'EUR'),
      (id: 'a3', name: 'Test Dollars', currency: 'USD'),
    ],
  );

  test('what is gone is dropped, but only when the app has told what is '
      'there', () {
    const config = WidgetConfig(
      buttons: ['@add', 'gone', 's1', '@drafts'],
      accounts: ['gone', 'a1'],
    );
    final clean = choices.clean(config);
    expect(clean.buttons, ['@add', 's1', '@drafts']);
    expect(clean.accounts, ['a1']);
    expect(const WidgetChoices(known: false).clean(config), same(config));
  });

  test('a total needs two accounts in one currency', () {
    expect(choices.canTotal(['a1']), isFalse);
    expect(choices.canTotal(['a1', 'a2']), isTrue);
    expect(choices.canTotal(['a1', 'a3']), isFalse);
  });
}

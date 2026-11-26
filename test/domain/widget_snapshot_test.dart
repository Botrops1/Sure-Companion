// What the home-screen widgets (issue #30) may know, and how a tap on them is
// described. All data here is invented.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/account.dart';
import 'package:sure_companion/domain/category.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/shortcut.dart';
import 'package:sure_companion/domain/widget_snapshot.dart';

Account account(
  String id,
  String name, {
  int cents = 1250,
  String currency = 'EUR',
  bool selected = true,
  bool showOnHome = true,
  String type = 'depository',
  DateTime? gone,
}) => Account(
  id: id,
  name: name,
  accountType: type,
  currency: currency,
  balanceCents: cents,
  fetchedAt: DateTime(2026, 11, 15),
  selected: selected,
  showOnHome: showOnHome,
  sortOrder: 0,
  goneOnServerAt: gone,
);

Shortcut shortcut(
  String id,
  String label, {
  EntryType type = EntryType.expense,
  String? categoryId,
}) => Shortcut(
  id: id,
  label: label,
  position: 0,
  type: type,
  categoryId: categoryId,
);

const food = EntryCategory(
  id: 'c-food',
  name: 'Food',
  color: '#e99537',
  icon: 'cake',
);

WidgetSnapshot build({
  List<Shortcut> shortcuts = const [],
  List<Account> accounts = const [],
  bool lockOn = false,
  bool Function(Shortcut)? hasProblem,
  EntryCategory? Function(String)? category,
}) => buildWidgetSnapshot(
  locale: 'de',
  lockOn: lockOn,
  shortcuts: shortcuts,
  accounts: accounts,
  categoryById: category ?? (id) => id == 'c-food' ? food : null,
  hasProblem: hasProblem ?? (_) => false,
  digitsOf: (c) => c == 'JPY' ? 0 : 2,
  balancesAt: DateTime(2026, 11, 15, 9, 30),
);

void main() {
  draftCountTests();
  group('accounts', () {
    test(
      'only accounts shown on the home screen that the server still lists',
      () {
        final snapshot = build(
          accounts: [
            account('a1', 'Test Wallet'),
            account('a2', 'Hidden', selected: false),
            account('a3', 'Gone', gone: DateTime(2026, 11, 1)),
            account('a4', 'Test Fund', type: 'investment'),
            account('a5', 'Test Dollars', currency: 'USD', cents: 700),
          ],
        );
        expect([for (final a in snapshot.accounts) a.id], ['a1', 'a5']);
        expect(snapshot.accounts.last.currency, 'USD');
        expect(snapshot.accounts.first.digits, 2);
      },
    );

    test(
      'an account added to the app but not on the home screen is left out',
      () {
        final snapshot = build(
          accounts: [
            account('a1', 'Test Wallet'),
            account('a2', 'Test Savings', showOnHome: false),
          ],
        );
        expect([for (final a in snapshot.accounts) a.id], ['a1']);
      },
    );

    test('the balance is in the file while the app lock is off', () {
      final snapshot = build(accounts: [account('a1', 'Test Wallet')]);
      final json = jsonDecode(snapshot.toJson()) as Map<String, Object?>;
      final a = (json['accounts']! as List).single as Map<String, Object?>;
      expect(a['balance'], 1250);
      expect(json['locked'], false);
      expect(json['balancesAt'], isNotNull);
    });

    test('with the app lock on, no balance is written at all', () {
      final snapshot = build(
        lockOn: true,
        accounts: [account('a1', 'Test Wallet', cents: 987654)],
      );
      final text = snapshot.toJson();
      final json = jsonDecode(text) as Map<String, Object?>;
      final a = (json['accounts']! as List).single as Map<String, Object?>;
      expect(a['balance'], isNull);
      expect(json['locked'], true);
      expect(json['balancesAt'], isNull);
      expect(text, isNot(contains('987654')));
    });
  });

  group('shortcut tiles', () {
    test('a shortcut with a category gets its colour and icon', () {
      final s = build(
        shortcuts: [shortcut('s1', 'Bakery', categoryId: 'c-food')],
      ).shortcuts.single;
      expect(s.tile, WidgetTileKind.category);
      expect(s.colorHex, '#e99537');
      expect(s.iconName, 'cake');
      expect(s.letter, 'F');
    });

    test(
      'without a category: a plain tile with the first letter of the name',
      () {
        final s = build(shortcuts: [shortcut('s1', 'bakery')]).shortcuts.single;
        expect(s.tile, WidgetTileKind.plain);
        expect(s.colorHex, isNull);
        expect(s.letter, 'B');
      },
    );

    test('a transfer shortcut gets the two-arrows tile, never a category', () {
      final s = build(
        shortcuts: [
          shortcut(
            's1',
            'To savings',
            type: EntryType.transferOut,
            categoryId: 'c-food',
          ),
        ],
      ).shortcuts.single;
      expect(s.tile, WidgetTileKind.transfer);
      expect(s.colorHex, isNull);
    });

    test('a shortcut with something gone gets the warning tile', () {
      final s = build(
        shortcuts: [shortcut('s1', 'Bakery', categoryId: 'c-food')],
        hasProblem: (_) => true,
      ).shortcuts.single;
      expect(s.tile, WidgetTileKind.problem);
      expect(s.colorHex, isNull);
    });

    test('a category the server stopped listing counts as no category', () {
      final s = build(
        shortcuts: [shortcut('s1', 'Bakery', categoryId: 'c-food')],
        category: (_) => EntryCategory(
          id: 'c-food',
          name: 'Food',
          color: '#e99537',
          goneOnServerAt: DateTime(2026, 11, 1),
        ),
      ).shortcuts.single;
      expect(s.tile, WidgetTileKind.plain);
    });

    test('the order of the shortcuts is kept, the file holds name and id', () {
      final snapshot = build(
        shortcuts: [shortcut('s2', 'Zoo'), shortcut('s1', 'Bakery')],
      );
      final json = jsonDecode(snapshot.toJson()) as Map<String, Object?>;
      expect(
        [for (final s in json['shortcuts']! as List) (s as Map)['label']],
        ['Zoo', 'Bakery'],
      );
      expect((json['shortcuts']! as List).first as Map, {
        'id': 's2',
        'label': 'Zoo',
      }, reason: 'no category, note or amount is written');
    });
  });

  test('a widget request knows whether it means "add a transaction"', () {
    expect(const WidgetLaunchAction.add().isAdd, isTrue);
    expect(const WidgetLaunchAction.shortcut('s1').isAdd, isFalse);
    expect(const WidgetLaunchAction.shortcut('s1').shortcutId, 's1');
  });
}

void draftCountTests() {
  test('the draft count is written as a plain number, locked or not', () {
    for (final locked in [false, true]) {
      final snapshot = buildWidgetSnapshot(
        locale: 'en',
        lockOn: locked,
        shortcuts: const [],
        accounts: const [],
        categoryById: (_) => null,
        hasProblem: (_) => false,
        digitsOf: (_) => 2,
        draftCount: 3,
      );
      expect(snapshot.draftCount, 3);
      expect(jsonDecode(snapshot.toJson())['drafts'], 3);
    }
  });

  test('the launch actions know what they are', () {
    expect(const WidgetLaunchAction.add().isAdd, isTrue);
    expect(const WidgetLaunchAction.drafts().kind, WidgetLaunchKind.drafts);
    expect(const WidgetLaunchAction.account('a1').accountId, 'a1');
    expect(const WidgetLaunchAction.shortcut('s1').shortcutId, 's1');
    expect(const WidgetLaunchAction.shortcut('s1').isAdd, isFalse);
  });
}

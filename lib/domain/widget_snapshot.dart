import 'dart:convert';

import 'account.dart';
import 'category.dart';
import 'shortcut.dart';

/// What the Android home-screen widgets (issue #30) are allowed to know.
///
/// A widget is drawn by Android without starting the app, so it cannot read the
/// encrypted database. The app therefore writes this small snapshot to a plain
/// file inside its private storage whenever the data changes (see
/// `WidgetSyncController`). Because that file is not encrypted, it holds only
/// what the widgets show:
/// - the buttons (name, and a picture drawn from the category's colour and icon),
/// - the accounts that can be picked for a balance widget, with their balance
///   **only while the app lock is off** (the owner's decision for issue #30:
///   with the lock on, the balance is neither stored nor shown).
///
/// Never logged, never sent to the server.
class WidgetSnapshot {
  const WidgetSnapshot({
    required this.locale,
    required this.locked,
    required this.shortcuts,
    required this.accounts,
    this.draftCount = 0,
    this.balancesAt,
  });

  /// An `intl` locale name (`en`, `de`, `pt_BR`): how the widget writes amounts.
  final String locale;

  /// The app lock is on, so [accounts] carry no balance.
  final bool locked;
  final List<WidgetShortcut> shortcuts;
  final List<WidgetAccount> accounts;

  /// How many drafts wait on the phone (issue #57). Only a number: no amounts
  /// or names, so it is written whether or not the app lock is on.
  final int draftCount;

  /// When the server last confirmed the balances (null: never, or locked).
  final DateTime? balancesAt;

  /// The text the Kotlin side reads. Fixed field names: `WidgetData.kt` uses them.
  String toJson() => jsonEncode({
    'v': 1,
    'locale': locale,
    'locked': locked,
    'balancesAt': balancesAt?.millisecondsSinceEpoch,
    'drafts': draftCount,
    'shortcuts': [for (final s in shortcuts) s.toMap()],
    'accounts': [for (final a in accounts) a.toMap()],
  });
}

/// The picture on a shortcut button of a widget.
enum WidgetTileKind {
  /// The category's colour with its icon (or its first letter).
  category,

  /// Two arrows: a transfer shortcut.
  transfer,

  /// A warning: the shortcut points at something that is gone.
  problem,

  /// No category: a neutral tile with the first letter of the name.
  plain,
}

class WidgetShortcut {
  const WidgetShortcut({
    required this.id,
    required this.label,
    required this.tile,
    this.colorHex,
    this.iconName,
    required this.letter,
  });

  final String id;

  /// The button's text (private; only in the plain file, never in a log).
  final String label;
  final WidgetTileKind tile;

  /// The category's colour as `#rrggbb`, or null.
  final String? colorHex;

  /// Sure's icon name of the category, or null.
  final String? iconName;

  /// First letter of the category (or the shortcut), for a tile without an icon.
  final String letter;

  Map<String, Object?> toMap() => {'id': id, 'label': label};
}

class WidgetAccount {
  const WidgetAccount({
    required this.id,
    required this.name,
    required this.currency,
    required this.digits,
    required this.balanceCents,
  });

  final String id;
  final String name;
  final String currency;

  /// Decimals of the currency's minor unit (2 for EUR, 0 for JPY).
  final int digits;

  /// Null while the app lock is on.
  final int? balanceCents;

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'currency': currency,
    'digits': digits,
    'balance': balanceCents,
  };
}

/// Builds the snapshot from what the screens already know.
///
/// - Accounts: the ones listed on the home screen that the server still lists,
///   in the user's order (issue #42: an account added to the app but not shown
///   on the home screen stays off the widget too).
/// - Shortcuts: all, in the user's order. One with something gone gets the
///   warning tile; tapping it opens the app, which asks what to do (M8).
/// - Balances: only when [lockOn] is false.
WidgetSnapshot buildWidgetSnapshot({
  required String locale,
  required bool lockOn,
  required List<Shortcut> shortcuts,
  required List<Account> accounts,
  required EntryCategory? Function(String id) categoryById,
  required bool Function(Shortcut) hasProblem,
  required int Function(String currency) digitsOf,
  int draftCount = 0,
  DateTime? balancesAt,
}) {
  final shownAccounts = [
    for (final a in accounts)
      if (a.selected && a.showOnHome && !a.isGone && a.isOfferable)
        WidgetAccount(
          id: a.id,
          name: a.name,
          currency: a.currency,
          digits: digitsOf(a.currency),
          balanceCents: lockOn ? null : a.balanceCents,
        ),
  ];
  final buttons = <WidgetShortcut>[];
  for (final s in shortcuts) {
    final category = s.categoryId == null || s.isTransfer
        ? null
        : categoryById(s.categoryId!);
    final usable = category != null && !category.isGone;
    final WidgetTileKind kind;
    if (hasProblem(s)) {
      kind = WidgetTileKind.problem;
    } else if (s.isTransfer) {
      kind = WidgetTileKind.transfer;
    } else if (usable) {
      kind = WidgetTileKind.category;
    } else {
      kind = WidgetTileKind.plain;
    }
    buttons.add(
      WidgetShortcut(
        id: s.id,
        label: s.label,
        tile: kind,
        colorHex: kind == WidgetTileKind.category ? category?.color : null,
        iconName: kind == WidgetTileKind.category ? category?.icon : null,
        letter: _firstLetter(
          kind == WidgetTileKind.category ? category!.name : s.label,
        ),
      ),
    );
  }
  return WidgetSnapshot(
    locale: locale,
    locked: lockOn,
    shortcuts: buttons,
    accounts: shownAccounts,
    draftCount: draftCount,
    balancesAt: lockOn ? null : balancesAt,
  );
}

String _firstLetter(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return '?';
  return String.fromCharCode(trimmed.runes.first).toUpperCase();
}

/// What a widget asked the app to do when it opened it.
enum WidgetLaunchKind { add, shortcut, drafts, account }

/// Something a widget asked the app to do when it opened it.
class WidgetLaunchAction {
  const WidgetLaunchAction.add()
    : kind = WidgetLaunchKind.add,
      shortcutId = null,
      accountId = null;
  const WidgetLaunchAction.shortcut(String this.shortcutId)
    : kind = WidgetLaunchKind.shortcut,
      accountId = null;

  /// Issue #57: the drafts button. The app opens the oldest draft, or just
  /// stays on the home screen when there is none.
  const WidgetLaunchAction.drafts()
    : kind = WidgetLaunchKind.drafts,
      shortcutId = null,
      accountId = null;

  /// Issue #57: one account of the budget widget. The app opens a new entry
  /// with that account chosen.
  const WidgetLaunchAction.account(String this.accountId)
    : kind = WidgetLaunchKind.account,
      shortcutId = null;

  final WidgetLaunchKind kind;

  /// Set for [WidgetLaunchKind.shortcut].
  final String? shortcutId;

  /// Set for [WidgetLaunchKind.account].
  final String? accountId;

  /// Open the empty entry form ("Add transaction").
  bool get isAdd => kind == WidgetLaunchKind.add;
}

import 'dart:convert';

/// What one home-screen widget shows (decision Q40): any mix of account
/// balances and buttons, in the user's order. `WidgetConfig.kt` reads and
/// writes the same text.
class WidgetConfig {
  const WidgetConfig({
    this.buttons = const [],
    this.accounts = const [],
    this.total = false,
    this.names = true,
  });

  /// The "New" and "Drafts" buttons. Shortcut ids are UUIDs, never "@…".
  static const String add = '@add';
  static const String drafts = '@drafts';

  /// [add], [drafts] or shortcut ids.
  final List<String> buttons;

  /// Account ids.
  final List<String> accounts;

  /// One total of [accounts] instead of each on its own.
  final bool total;

  /// Names under the buttons.
  final bool names;

  bool get isEmpty => buttons.isEmpty && accounts.isEmpty;

  WidgetConfig copyWith({
    List<String>? buttons,
    List<String>? accounts,
    bool? total,
    bool? names,
  }) => WidgetConfig(
    buttons: buttons ?? this.buttons,
    accounts: accounts ?? this.accounts,
    total: total ?? this.total,
    names: names ?? this.names,
  );

  String toJson() => jsonEncode({
    'buttons': buttons,
    'accounts': accounts,
    'total': total,
    'names': names,
  });

  static WidgetConfig parse(String text) {
    try {
      final map = jsonDecode(text) as Map<String, Object?>;
      return WidgetConfig(
        buttons: [...(map['buttons'] as List? ?? const []).cast<String>()],
        accounts: [...(map['accounts'] as List? ?? const []).cast<String>()],
        total: map['total'] as bool? ?? false,
        names: map['names'] as bool? ?? true,
      );
    } catch (_) {
      return const WidgetConfig();
    }
  }
}

/// Everything the settings of a widget can offer: what the app last wrote for
/// the widgets (`WidgetSnapshot`), without the balances.
class WidgetChoices {
  const WidgetChoices({
    required this.known,
    this.locked = false,
    this.shortcuts = const [],
    this.accounts = const [],
  });

  /// False until the app has written something for the widgets.
  final bool known;

  /// The app lock is on: widgets show no balance.
  final bool locked;
  final List<({String id, String label})> shortcuts;
  final List<({String id, String name, String currency})> accounts;

  /// Reads `WidgetSnapshot.toJson`; null or broken text means "nothing yet".
  static WidgetChoices parse(String? snapshot) {
    if (snapshot == null) return const WidgetChoices(known: false);
    try {
      final map = jsonDecode(snapshot) as Map<String, Object?>;
      return WidgetChoices(
        known: true,
        locked: map['locked'] as bool? ?? false,
        shortcuts: [
          for (final s in (map['shortcuts'] as List).cast<Map>())
            (id: s['id'] as String, label: s['label'] as String),
        ],
        accounts: [
          for (final a in (map['accounts'] as List).cast<Map>())
            (
              id: a['id'] as String,
              name: a['name'] as String,
              currency: a['currency'] as String,
            ),
        ],
      );
    } catch (_) {
      return const WidgetChoices(known: false);
    }
  }

  /// [config] without shortcuts and accounts that are gone. Unchanged while
  /// nothing is known, so a choice is never lost by looking too early.
  WidgetConfig clean(WidgetConfig config) {
    if (!known) return config;
    final shortcutIds = {for (final s in shortcuts) s.id};
    final accountIds = {for (final a in accounts) a.id};
    return config.copyWith(
      buttons: [
        for (final b in config.buttons)
          if (b == WidgetConfig.add ||
              b == WidgetConfig.drafts ||
              shortcutIds.contains(b))
            b,
      ],
      accounts: [
        for (final a in config.accounts)
          if (accountIds.contains(a)) a,
      ],
    );
  }

  /// A total needs at least two accounts, all in one currency.
  bool canTotal(List<String> chosen) =>
      chosen.length > 1 &&
      {
            for (final a in accounts)
              if (chosen.contains(a.id)) a.currency,
          }.length ==
          1;
}

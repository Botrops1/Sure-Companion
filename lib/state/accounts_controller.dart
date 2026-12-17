import 'package:flutter/foundation.dart';

import '../data/db/database_holder.dart';
import '../data/db/database_opener.dart';
import '../data/repo/accounts_repository.dart';
import '../data/repo/family_settings_repository.dart';
import '../data/repo/preferences_repository.dart';
import '../domain/account.dart';
import '../domain/money.dart';
import '../security/secret_store.dart';

/// What the home screen and the accounts setup screen show. Reads only the
/// local database (plan 3.1), and reloads whenever it changes.
class AccountsController extends ChangeNotifier {
  AccountsController(
    this._accounts,
    this._family,
    this._holder, {
    this._preferences,
  }) {
    _accounts.addListener(load);
    _family.addListener(load);
    _holder.addListener(load);
    // A changed number format must show at once, everywhere.
    _preferences?.addListener(load);
  }

  final AccountsRepository _accounts;
  final FamilySettingsRepository _family;
  final DatabaseHolder _holder;
  final PreferencesRepository? _preferences;

  bool _loaded = false;
  bool _loading = false;
  bool _again = false;
  bool _disposed = false;

  List<Account> _added = const [];
  List<Account> _onHome = const [];
  List<Account> _available = const [];
  List<Money> _totals = const [];
  List<AccountGroup> _groups = const [];
  Map<String, String> _names = const {};
  Map<String, Account> _byId = const {};
  DateTime? _updatedAt;
  MoneyFormat _money = MoneyFormat(null);
  String? _familyLocale;
  String? _numberFormatOverride;
  bool _statsAllAccounts = false;
  String _familyCurrency = 'EUR';

  /// False until the first read of the database has finished.
  bool get loaded => _loaded;

  /// Accounts added to the app, in the user's order: the ones the entry form,
  /// transfers, shortcuts and the history filter offer. Includes accounts the
  /// server stopped listing (the user decides what to do).
  List<Account> get added => _added;

  /// The added accounts that are also listed on the home screen (issue #42),
  /// in the user's order.
  List<Account> get onHome => _onHome;

  /// Accounts the user may still add: offered kinds, not added, still on the
  /// server. Sorted by kind, then by name (issue #42).
  List<Account> get available => _available;

  /// Sum of the accounts on the home screen per currency, without accounts
  /// that are gone.
  List<Money> get totals => _totals;

  /// The accounts on the home screen grouped by currency, each with its total
  /// (issue #29).
  List<AccountGroup> get groups => _groups;

  /// When the server last answered with the account list.
  DateTime? get updatedAt => _updatedAt;

  /// The name of any account the phone knows (also one that is not shown or
  /// that the server stopped listing), or null. For the waiting screen.
  String? accountName(String id) => _names[id];

  /// Any account the phone knows (also one that is not shown or that the
  /// server stopped listing), or null.
  Account? accountById(String id) => _byId[id];

  /// Writes amounts the way the user chose in the settings, or else the way
  /// the family's locale does.
  MoneyFormat get money => _money;

  /// The family's locale and currency from Sure (for the number format
  /// settings, which show an example of "same as Sure").
  String? get familyLocale => _familyLocale;
  String get familyCurrency => _familyCurrency;

  /// The number format the user chose in the settings (an `intl` locale), or
  /// null for "same as Sure".
  String? get numberFormatOverride => _numberFormatOverride;

  /// Changes the number format ([locale] null = same as Sure). Every screen
  /// that shows an amount follows at once.
  Future<void> setNumberFormat(String? locale) async {
    await _preferences?.setNumberFormat(locale);
  }

  /// The monthly stats count every account added to the app (true) or only
  /// the ones on the home screen (false). Stored, so the stats open the way
  /// the user left them (issue #106).
  bool get statsAllAccounts => _statsAllAccounts;

  /// Changes the monthly stats' Home | All choice: the screen follows at
  /// once, and the choice is stored for the next visit.
  Future<void> setStatsAllAccounts(bool all) async {
    if (_statsAllAccounts == all) return;
    _statsAllAccounts = all;
    if (!_disposed) notifyListeners();
    await _preferences?.setStatsAllAccounts(all);
  }

  /// Has the app ever downloaded the account list? (Not the same as "is
  /// there anything to choose": a server may only have investment accounts.)
  bool get hasDownloadedAccounts => _updatedAt != null;

  Future<void> load() async {
    if (_loading) {
      _again = true;
      return;
    }
    _loading = true;
    try {
      do {
        _again = false;
        await _loadOnce();
      } while (_again && !_disposed);
    } finally {
      _loading = false;
    }
  }

  Future<void> _loadOnce() async {
    try {
      final all = await _accounts.loadAll();
      final family = await _family.load();
      final updated = await _accounts.lastUpdated();
      if (_disposed) return;

      _added = [
        for (final a in all)
          if (a.selected) a,
      ];
      _onHome = [
        for (final a in _added)
          if (a.showOnHome) a,
      ];
      _available = [
        for (final a in all)
          if (!a.selected && a.isOfferable && !a.isGone) a,
      ]..sort(compareAccountsByTypeThenName);
      _names = {for (final a in all) a.id: a.name};
      _byId = {for (final a in all) a.id: a};
      _updatedAt = updated;
      final override = await _preferences?.numberFormat();
      _numberFormatOverride = override;
      _statsAllAccounts =
          await _preferences?.statsAllAccounts() ?? _statsAllAccounts;
      _familyLocale = family?.locale;
      _familyCurrency = family?.currency ?? 'EUR';
      _money = MoneyFormat(override ?? family?.locale);
      _totals = _totalsOf(_onHome);
      _groups = groupAccountsByCurrency(_onHome);
    } catch (e) {
      // A storage failure is reported by the connection controller. The lists
      // stay as they were.
      if (e is! SecretStoreException && e is! DatabaseOpenException) rethrow;
    }
    _loaded = true;
    if (!_disposed) notifyListeners();
  }

  static List<Money> _totalsOf(List<Account> accounts) {
    final byCurrency = <String, int>{};
    for (final a in accounts) {
      if (a.isGone) continue;
      byCurrency[a.currency] = (byCurrency[a.currency] ?? 0) + a.balanceCents;
    }
    return [for (final e in byCurrency.entries) Money(e.value, e.key)];
  }

  /// Adds an account to the app (it is listed on the home screen at first).
  Future<void> add(String id) => _accounts.setSelected(id, true);

  /// Removes an account from the app. It is offered again in the list of
  /// accounts that can be added.
  Future<void> remove(String id) => _accounts.setSelected(id, false);

  /// Lists an added account on the home screen, or not.
  Future<void> setOnHome(String id, bool show) =>
      _accounts.setShowOnHome(id, show);

  /// For `ReorderableListView.onReorderItem`: [newIndex] is the position the
  /// account ends up at.
  Future<void> reorder(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= _added.length) return;
    newIndex = newIndex.clamp(0, _added.length - 1);
    if (newIndex == oldIndex) return;
    final next = [..._added];
    next.insert(newIndex, next.removeAt(oldIndex));
    // Show the new order at once; the database write follows.
    _added = next;
    _onHome = [
      for (final a in next)
        if (a.showOnHome) a,
    ];
    _groups = groupAccountsByCurrency(_onHome);
    notifyListeners();
    await _accounts.reorderSelected([for (final a in next) a.id]);
  }

  @override
  void dispose() {
    _disposed = true;
    _accounts.removeListener(load);
    _family.removeListener(load);
    _holder.removeListener(load);
    _preferences?.removeListener(load);
    super.dispose();
  }
}

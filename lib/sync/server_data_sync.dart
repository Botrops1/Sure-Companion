import '../api/family_settings.dart';
import 'accounts_sync.dart';
import 'categories_sync.dart';
import 'connection_service.dart';
import 'lookups_sync.dart';
import 'usage_seed.dart';

/// Everything downloaded after a successful connection check: the accounts
/// (every check), the categories, tags and merchants (when older than 24 h, or
/// on request) and, now and then, the last 90 days for the "most used" order and
/// the note suggestions.
/// Sending the waiting entries is the queue's job (`QueueSync`, started by
/// `SyncController`), which runs after this.
class ServerDataSync {
  ServerDataSync(this._accounts, this._categories, this._lookups, [this._seed]);

  final AccountsSync _accounts;
  final CategoriesSync _categories;
  final LookupsSync _lookups;

  /// Null in tests that do not look at the suggestions.
  final UsageSeed? _seed;

  /// Forgets what was downloaded for the old family (a confirmed switch).
  Future<void> forgetCachedData() async {
    await _accounts.forgetCachedData();
    await _categories.forgetCachedData();
    await _lookups.forgetCachedData();
  }

  /// Accounts first, then the categories, tags and merchants, each only if the
  /// one before went well. [forceLookups] downloads the lists even if they are
  /// recent. The 90-day seed is a convenience and never changes the outcome.
  Future<ConnectionOutcome> run(
    AddressChoice choice,
    String apiKey,
    FamilySettings family, {
    bool forceLookups = false,
  }) async {
    final accounts = await _accounts.run(choice, apiKey, family);
    if (accounts != ConnectionOutcome.connected) return accounts;
    final categories = await _categories.run(
      choice,
      apiKey,
      force: forceLookups,
    );
    if (categories != ConnectionOutcome.connected) return categories;
    final lookups = await _lookups.run(choice, apiKey, force: forceLookups);
    if (lookups != ConnectionOutcome.connected) return lookups;
    await _seed?.run(choice, apiKey);
    return ConnectionOutcome.connected;
  }
}

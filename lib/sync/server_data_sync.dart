import '../api/family_settings.dart';
import 'accounts_sync.dart';
import 'categories_sync.dart';
import 'connection_service.dart';

/// Everything downloaded after a successful connection check: the accounts
/// (every check) and the categories (when older than 24 h, or on request).
/// Sending the waiting entries is the queue's job (`QueueSync`, started by
/// `SyncController`), which runs after this.
class ServerDataSync {
  ServerDataSync(this._accounts, this._categories);

  final AccountsSync _accounts;
  final CategoriesSync _categories;

  /// Forgets what was downloaded for the old family (a confirmed switch).
  Future<void> forgetCachedData() async {
    await _accounts.forgetCachedData();
    await _categories.forgetCachedData();
  }

  /// Accounts first, then the categories, only if the accounts went well.
  /// [forceLookups] downloads the categories even if they are recent.
  Future<ConnectionOutcome> run(
    AddressChoice choice,
    String apiKey,
    FamilySettings family, {
    bool forceLookups = false,
  }) async {
    final accounts = await _accounts.run(choice, apiKey, family);
    if (accounts != ConnectionOutcome.connected) return accounts;
    return _categories.run(choice, apiKey, force: forceLookups);
  }
}

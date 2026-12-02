import '../api/sure_api_client.dart';
import '../data/db/database_holder.dart';
import '../data/repo/accounts_repository.dart';
import '../data/repo/budgets_repository.dart';
import '../data/repo/categories_repository.dart';
import '../data/repo/connection_repository.dart';
import '../data/repo/entries_repository.dart';
import '../data/repo/family_settings_repository.dart';
import '../data/repo/lookups_repository.dart';
import '../data/repo/settings_repository.dart';
import '../security/secret_store.dart';
import '../state/connection_controller.dart';
import '../state/sync_controller.dart';
import '../sync/accounts_sync.dart';
import '../sync/budgets_sync.dart';
import '../sync/categories_sync.dart';
import '../sync/connection_service.dart';
import '../sync/entry_changes.dart';
import '../sync/entry_uploader.dart';
import '../sync/lookups_sync.dart';
import '../sync/merchant_creator.dart';
import '../sync/tag_creator.dart';
import '../sync/queue_sync.dart';
import '../sync/server_data_sync.dart';
import '../sync/transactions_sync.dart';
import '../sync/usage_seed.dart';

/// Everything that sends waiting entries to the server, wired together. Used by
/// `main()` (the app) and by the background check (issue #17), so both run
/// exactly the same code.
class SyncStack {
  SyncStack({
    required SureApiClient api,
    required SecretStore secrets,
    required DatabaseHolder database,
    String appVersion = 'unknown',
  }) : accounts = AccountsRepository(database),
       family = FamilySettingsRepository(database),
       categories = CategoriesRepository(database),
       entries = EntriesRepository(database),
       lookups = LookupsRepository(database),
       budgets = BudgetsRepository(database) {
    final accountsSync = AccountsSync(api, accounts, family);
    connection = ConnectionController(
      ConnectionRepository(secrets, SettingsRepository(database)),
      ConnectionService(api, appVersion: appVersion),
      ServerDataSync(
        accountsSync,
        CategoriesSync(api, categories),
        LookupsSync(api, lookups),
        UsageSeed(api, accounts, categories, lookups, entries),
      ),
    );
    final merchants = MerchantCreator(api, entries, lookups);
    final tags = TagCreator(api, entries, lookups);
    final uploader = EntryUploader(api, entries, accountsSync, merchants, tags);
    sync = SyncController(
      connection,
      entries,
      QueueSync(
        entries,
        accounts,
        categories,
        lookups,
        uploader,
        EntryChangeUploader(api, entries, uploader, merchants, tags),
      ),
      uploader,
      TransactionsSync(api, accounts, family, entries),
      budgets: BudgetsSync(api, budgets),
    );
  }

  final AccountsRepository accounts;
  final FamilySettingsRepository family;
  final CategoriesRepository categories;
  final EntriesRepository entries;
  final LookupsRepository lookups;
  final BudgetsRepository budgets;
  late final ConnectionController connection;
  late final SyncController sync;
}

import 'package:sure_companion/data/db/database_holder.dart';
import 'package:sure_companion/data/repo/accounts_repository.dart';
import 'package:sure_companion/data/repo/categories_repository.dart';
import 'package:sure_companion/data/repo/connection_repository.dart';
import 'package:sure_companion/data/repo/entries_repository.dart';
import 'package:sure_companion/data/repo/family_settings_repository.dart';
import 'package:sure_companion/data/repo/settings_repository.dart';
import 'package:sure_companion/security/safe_logger.dart';
import 'package:sure_companion/state/accounts_controller.dart';
import 'package:sure_companion/state/connection_controller.dart';
import 'package:sure_companion/state/entries_controller.dart';
import 'package:sure_companion/sync/accounts_sync.dart';
import 'package:sure_companion/sync/categories_sync.dart';
import 'package:sure_companion/sync/entry_uploader.dart';
import 'package:sure_companion/sync/server_data_sync.dart';
import 'package:sure_companion/sync/connection_service.dart';

import 'fake_sure.dart';
import 'memory_secret_store.dart';
import 'test_database.dart';

/// Everything below the screens, wired to a fake server, an in-memory secure
/// storage and an in-memory database. "Restarting the app" is a new
/// [newConnection] / [newAccounts] on the same environment: the storage and
/// the database stay.
class AppEnv {
  AppEnv({
    FakeSure? sure,
    MemorySecretStore? store,
    DateTime Function()? clock,
    DatabaseHolder? holder,
  }) : sure = sure ?? (FakeSure()..upHosts.add('sure.example.ts.net')),
       store = store ?? MemorySecretStore(),
       clock = clock ?? DateTime.now,
       holder = holder ?? memoryHolder() {
    settings = SettingsRepository(this.holder);
    accounts = AccountsRepository(this.holder);
    family = FamilySettingsRepository(this.holder);
    categories = CategoriesRepository(this.holder);
    entries = EntriesRepository(this.holder, clock: this.clock);
  }

  final FakeSure sure;
  final MemorySecretStore store;
  final DateTime Function() clock;
  final SafeLogger log = SafeLogger();
  final DatabaseHolder holder;

  late final SettingsRepository settings;
  late final AccountsRepository accounts;
  late final FamilySettingsRepository family;
  late final CategoriesRepository categories;
  late final EntriesRepository entries;

  ConnectionRepository newConnectionRepository() =>
      ConnectionRepository(store, settings, logger: log);

  ConnectionController newConnection() {
    final api = sure.client(logger: log);
    return ConnectionController(
      newConnectionRepository(),
      ConnectionService(api),
      ServerDataSync(
        AccountsSync(api, accounts, family, logger: log, clock: clock),
        CategoriesSync(api, categories, logger: log, clock: clock),
      ),
      logger: log,
      clock: clock,
    );
  }

  /// How long after an upload the accounts are read again. Tests that look at
  /// the balance wait for it with a fake clock.
  Duration balanceRefreshDelay = const Duration(seconds: 10);

  EntryUploader newUploader() {
    final api = sure.client(logger: log);
    return EntryUploader(
      api,
      entries,
      AccountsSync(api, accounts, family, logger: log, clock: clock),
      logger: log,
      balanceRefreshDelay: balanceRefreshDelay,
    );
  }

  EntriesController newEntries(ConnectionController connection) =>
      EntriesController(
        entries,
        categories,
        family,
        holder,
        connection,
        newUploader(),
        logger: log,
      );

  AccountsController newAccounts() =>
      AccountsController(accounts, family, holder);

  Future<void> dispose() => holder.close();
}

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/io_client.dart';

import 'api/sure_api_client.dart';
import 'app/app.dart';
import 'app/app_info.dart';
import 'data/db/database_holder.dart';
import 'data/repo/accounts_repository.dart';
import 'data/repo/categories_repository.dart';
import 'data/repo/connection_repository.dart';
import 'data/repo/entries_repository.dart';
import 'data/repo/family_settings_repository.dart';
import 'data/repo/settings_repository.dart';
import 'security/safe_logger.dart';
import 'security/secret_store.dart';
import 'state/accounts_controller.dart';
import 'state/connection_controller.dart';
import 'state/entries_controller.dart';
import 'state/sync_controller.dart';
import 'sync/accounts_sync.dart';
import 'sync/categories_sync.dart';
import 'sync/server_data_sync.dart';
import 'sync/entry_changes.dart';
import 'sync/entry_uploader.dart';
import 'sync/queue_sync.dart';
import 'sync/transactions_sync.dart';
import 'sync/connection_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  installSafeErrorHandlers(SafeLogger.instance);
  SafeLogger.instance.log(LogEvent.appStart);

  // Connect timeout 5 s (plan 6.3). The API client sets the other timeouts.
  final httpClient = IOClient(
    HttpClient()..connectionTimeout = const Duration(seconds: 5),
  );
  final api = SureApiClient(httpClient: httpClient);
  final secrets = FlutterSecretStore();
  // One encrypted database for the whole app, opened on first use.
  final database = DatabaseHolder.encrypted(secrets);
  final accountsRepo = AccountsRepository(database);
  final familyRepo = FamilySettingsRepository(database);
  final categoriesRepo = CategoriesRepository(database);
  final entriesRepo = EntriesRepository(database);
  final accountsSync = AccountsSync(api, accountsRepo, familyRepo);
  final connection = ConnectionController(
    ConnectionRepository(secrets, SettingsRepository(database)),
    ConnectionService(api),
    ServerDataSync(accountsSync, CategoriesSync(api, categoriesRepo)),
  );
  final accounts = AccountsController(accountsRepo, familyRepo, database);
  final uploader = EntryUploader(api, entriesRepo, accountsSync);
  final sync = SyncController(
    connection,
    entriesRepo,
    QueueSync(
      entriesRepo,
      accountsRepo,
      categoriesRepo,
      uploader,
      EntryChangeUploader(api, entriesRepo, uploader),
    ),
    uploader,
    TransactionsSync(api, accountsRepo, familyRepo, entriesRepo),
  );
  final entries = EntriesController(
    entriesRepo,
    categoriesRepo,
    familyRepo,
    database,
    sync,
  );

  // Starts reading the stored settings. The app shows a spinner until done.
  // When the connection check is over, waiting entries are sent and the month
  // is downloaded (plan 6.1: sync on app start).
  unawaited(connection.load().then((_) => sync.syncNow(download: true)));
  unawaited(accounts.load());
  unawaited(entries.load());
  runApp(
    SureCompanionApp(
      appInfo: loadAppInfo(),
      connection: connection,
      accounts: accounts,
      entries: entries,
      sync: sync,
    ),
  );
}

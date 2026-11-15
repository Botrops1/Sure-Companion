import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:http/io_client.dart';

import 'api/sure_api_client.dart';
import 'app/app.dart';
import 'app/app_info.dart';
import 'data/db/database_holder.dart';
import 'data/repo/accounts_repository.dart';
import 'data/repo/budgets_repository.dart';
import 'data/repo/categories_repository.dart';
import 'data/repo/connection_repository.dart';
import 'data/repo/diagnostics_repository.dart';
import 'data/repo/entries_repository.dart';
import 'data/repo/family_settings_repository.dart';
import 'data/repo/lookups_repository.dart';
import 'data/repo/preferences_repository.dart';
import 'data/repo/settings_repository.dart';
import 'data/repo/shortcuts_repository.dart';
import 'security/app_authenticator.dart';
import 'security/safe_logger.dart';
import 'security/home_widgets.dart';
import 'security/screen_privacy.dart';
import 'security/secret_store.dart';
import 'state/accounts_controller.dart';
import 'state/connection_controller.dart';
import 'state/diagnostics_persister.dart';
import 'state/entries_controller.dart';
import 'state/lock_controller.dart';
import 'state/lookups_controller.dart';
import 'state/shortcuts_controller.dart';
import 'state/sync_controller.dart';
import 'state/widget_launch_controller.dart';
import 'state/widget_sync_controller.dart';
import 'sync/accounts_sync.dart';
import 'sync/categories_sync.dart';
import 'sync/server_data_sync.dart';
import 'sync/entry_changes.dart';
import 'sync/entry_uploader.dart';
import 'sync/lookups_sync.dart';
import 'sync/merchant_creator.dart';
import 'sync/usage_seed.dart';
import 'sync/budgets_sync.dart';
import 'sync/queue_sync.dart';
import 'sync/transactions_sync.dart';
import 'sync/connection_service.dart';
import 'ui/widget_tiles.dart';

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
  // Keeps the last 200 log events across restarts (issue #22).
  unawaited(
    DiagnosticsPersister(
      SafeLogger.instance,
      DiagnosticsRepository(database),
    ).start(),
  );
  final accountsRepo = AccountsRepository(database);
  final familyRepo = FamilySettingsRepository(database);
  final categoriesRepo = CategoriesRepository(database);
  final entriesRepo = EntriesRepository(database);
  final lookupsRepo = LookupsRepository(database);
  final budgetsRepo = BudgetsRepository(database);
  final accountsSync = AccountsSync(api, accountsRepo, familyRepo);
  final connection = ConnectionController(
    ConnectionRepository(secrets, SettingsRepository(database)),
    ConnectionService(api),
    ServerDataSync(
      accountsSync,
      CategoriesSync(api, categoriesRepo),
      LookupsSync(api, lookupsRepo),
      UsageSeed(api, accountsRepo, categoriesRepo, lookupsRepo, entriesRepo),
    ),
  );
  final preferencesRepo = PreferencesRepository(SettingsRepository(database));
  final accounts = AccountsController(
    accountsRepo,
    familyRepo,
    database,
    preferences: preferencesRepo,
  );
  final merchants = MerchantCreator(api, entriesRepo, lookupsRepo);
  final uploader = EntryUploader(api, entriesRepo, accountsSync, merchants);
  final sync = SyncController(
    connection,
    entriesRepo,
    QueueSync(
      entriesRepo,
      accountsRepo,
      categoriesRepo,
      lookupsRepo,
      uploader,
      EntryChangeUploader(api, entriesRepo, uploader, merchants),
    ),
    uploader,
    TransactionsSync(api, accountsRepo, familyRepo, entriesRepo),
    budgets: BudgetsSync(api, budgetsRepo),
  );
  final entries = EntriesController(
    entriesRepo,
    categoriesRepo,
    familyRepo,
    database,
    sync,
    budgets: budgetsRepo,
  );
  final lookups = LookupsController(lookupsRepo, database, entriesRepo);
  final shortcuts = ShortcutsController(
    ShortcutsRepository(database),
    database,
  );

  final lock = LockController(
    preferencesRepo,
    LocalAuthAuthenticator(),
    const PlatformScreenPrivacy(),
  );

  // Home-screen widgets (issue #30): what they show, and what a tap on them asks.
  final homeWidgets = PlatformHomeWidgets();
  final widgetLaunch = WidgetLaunchController(homeWidgets);
  WidgetSyncController(
    homeWidgets,
    accounts,
    shortcuts,
    entries,
    lookups,
    lock,
    renderWidgetTile,
  ).start();
  unawaited(widgetLaunch.start());

  // Starts reading the stored settings. The app shows a spinner until done.
  // When the connection check is over, waiting entries are sent and the month
  // is downloaded (plan 6.1: sync on app start).
  unawaited(connection.load().then((_) => sync.syncNow(download: true)));
  unawaited(accounts.load());
  unawaited(entries.load());
  unawaited(lookups.load());
  unawaited(shortcuts.load());
  // Until the lock setting is read, the app shows a blank screen, never content.
  unawaited(lock.load());
  runApp(
    SureCompanionApp(
      appInfo: loadAppInfo(),
      connection: connection,
      accounts: accounts,
      entries: entries,
      lookups: lookups,
      shortcuts: shortcuts,
      sync: sync,
      lock: lock,
      widgetLaunch: widgetLaunch,
    ),
  );
}

import 'dart:async';

import 'package:flutter/foundation.dart'
    show LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import 'api/app_api_client.dart';
import 'app/app.dart';
import 'app/sync_stack.dart';
import 'app/app_info.dart';
import 'data/db/database_holder.dart';
import 'data/repo/diagnostics_repository.dart';
import 'data/repo/drafts_repository.dart';
import 'data/repo/notification_rules_repository.dart';
import 'data/repo/preferences_repository.dart';
import 'data/repo/settings_repository.dart';
import 'data/repo/shortcuts_repository.dart';
import 'background/alert_notifier.dart';
import 'background/background_scheduler.dart';
import 'data/repo/background_repository.dart';
import 'security/app_authenticator.dart';
import 'security/safe_logger.dart';
import 'security/home_widgets.dart';
import 'security/notification_reader.dart';
import 'security/boot_clock.dart';
import 'security/screen_privacy.dart';
import 'security/secret_store.dart';
import 'state/accounts_controller.dart';
import 'state/background_controller.dart';
import 'state/drafts_controller.dart';
import 'state/diagnostics_persister.dart';
import 'state/entries_controller.dart';
import 'state/lock_controller.dart';
import 'state/lookups_controller.dart';
import 'state/notification_reader_controller.dart';
import 'state/shortcuts_controller.dart';
import 'state/widget_launch_controller.dart';
import 'state/widget_sync_controller.dart';
import 'security/widget_settings_host.dart';
import 'ui/widget_settings_screen.dart';
import 'ui/widget_tiles.dart';

/// Started by Android instead of [main] for the settings of a home-screen
/// widget (`WidgetSettingsActivity.kt`, decision Q40). It opens no database and
/// needs no key: it knows only the file the app wrote for the widgets.
@pragma('vm:entry-point')
void widgetSettingsMain() {
  WidgetsFlutterBinding.ensureInitialized();
  installSafeErrorHandlers(SafeLogger.instance);
  runApp(const WidgetSettingsApp(host: PlatformWidgetSettingsHost()));
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  installSafeErrorHandlers(SafeLogger.instance);
  SafeLogger.instance.log(LogEvent.appStart);
  // The Geist font's licence in the About screen's licence list (issue #101).
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Geist font',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });

  final secrets = FlutterSecretStore();
  // One encrypted database for the whole app, opened on first use.
  final database = DatabaseHolder.encrypted(secrets);
  // Keeps the last 200 log events across restarts (issue #22).
  final diagnostics = DiagnosticsPersister(
    SafeLogger.instance,
    DiagnosticsRepository(database),
  );
  unawaited(diagnostics.start());
  // The same wiring the background check uses (issue #17).
  final appInfo = await loadAppInfo();
  final stack = SyncStack(
    api: createAppApiClient(),
    secrets: secrets,
    database: database,
    appVersion: appInfo.version,
  );
  final accountsRepo = stack.accounts;
  final familyRepo = stack.family;
  final categoriesRepo = stack.categories;
  final entriesRepo = stack.entries;
  final lookupsRepo = stack.lookups;
  final budgetsRepo = stack.budgets;
  final connection = stack.connection;
  final sync = stack.sync;
  final preferencesRepo = PreferencesRepository(SettingsRepository(database));
  final accounts = AccountsController(
    accountsRepo,
    familyRepo,
    database,
    preferences: preferencesRepo,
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

  // Drafts and payment notifications (decision Q25). The reader is off until
  // the user switches it on.
  final draftsRepo = DraftsRepository(database);
  final drafts = DraftsController(
    draftsRepo,
    database,
    entriesChanges: entriesRepo,
  );
  final notificationReader = NotificationReaderController(
    PlatformNotificationReader(),
    NotificationRulesRepository(database),
    draftsRepo,
    SettingsRepository(database),
    currencyOfAccount: (id) => accounts.accountById(id)?.currency,
    familyCurrency: () => accounts.familyCurrency,
  );

  final lock = LockController(
    preferencesRepo,
    LocalAuthAuthenticator(),
    const PlatformScreenPrivacy(),
    clock: const PlatformBootClock(),
  );

  // The optional background check (issue #17): off until the user switches it on.
  final background = BackgroundController(
    BackgroundRepository(SettingsRepository(database)),
    WorkmanagerScheduler(),
    LocalAlertNotifier(),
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
    drafts,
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
  unawaited(drafts.load());
  unawaited(notificationReader.start());
  // Until the lock setting is read, the app shows a blank screen, never content.
  unawaited(lock.load());
  unawaited(background.load());
  runApp(
    SureCompanionApp(
      appInfo: Future.value(appInfo),
      connection: connection,
      accounts: accounts,
      entries: entries,
      lookups: lookups,
      shortcuts: shortcuts,
      sync: sync,
      lock: lock,
      widgetLaunch: widgetLaunch,
      background: background,
      drafts: drafts,
      notificationReader: notificationReader,
      diagnostics: diagnostics,
    ),
  );
}

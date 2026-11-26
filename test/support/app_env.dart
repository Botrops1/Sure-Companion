import 'package:sure_companion/data/db/database_holder.dart';
import 'package:sure_companion/data/repo/accounts_repository.dart';
import 'package:sure_companion/data/repo/budgets_repository.dart';
import 'package:sure_companion/data/repo/categories_repository.dart';
import 'package:sure_companion/data/repo/connection_repository.dart';
import 'package:sure_companion/data/repo/entries_repository.dart';
import 'package:sure_companion/data/repo/family_settings_repository.dart';
import 'package:sure_companion/data/repo/lookups_repository.dart';
import 'package:sure_companion/data/repo/preferences_repository.dart';
import 'package:sure_companion/data/repo/settings_repository.dart';
import 'package:sure_companion/data/repo/shortcuts_repository.dart';
import 'package:sure_companion/data/repo/drafts_repository.dart';
import 'package:sure_companion/data/repo/notification_rules_repository.dart';
import 'package:sure_companion/state/drafts_controller.dart';
import 'package:sure_companion/state/notification_reader_controller.dart';
import 'package:sure_companion/security/safe_logger.dart';
import 'package:sure_companion/state/accounts_controller.dart';
import 'package:sure_companion/state/connection_controller.dart';
import 'package:sure_companion/state/entries_controller.dart';
import 'package:sure_companion/state/lock_controller.dart';
import 'package:sure_companion/state/lookups_controller.dart';
import 'package:sure_companion/state/shortcuts_controller.dart';
import 'package:sure_companion/state/sync_controller.dart';
import 'package:sure_companion/sync/accounts_sync.dart';
import 'package:sure_companion/sync/categories_sync.dart';
import 'package:sure_companion/sync/entry_changes.dart';
import 'package:sure_companion/sync/entry_uploader.dart';
import 'package:sure_companion/sync/lookups_sync.dart';
import 'package:sure_companion/sync/merchant_creator.dart';
import 'package:sure_companion/sync/tag_creator.dart';
import 'package:sure_companion/sync/usage_seed.dart';
import 'package:sure_companion/sync/budgets_sync.dart';
import 'package:sure_companion/sync/queue_sync.dart';
import 'package:sure_companion/sync/server_data_sync.dart';
import 'package:sure_companion/sync/transactions_sync.dart';
import 'package:sure_companion/sync/connection_service.dart';

import 'package:sure_companion/data/repo/background_repository.dart';
import 'package:sure_companion/state/background_controller.dart';

import 'fake_background.dart';
import 'fake_lock.dart';
import 'fake_notification_reader.dart';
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
    preferences = PreferencesRepository(settings);
    accounts = AccountsRepository(this.holder);
    family = FamilySettingsRepository(this.holder);
    categories = CategoriesRepository(this.holder);
    budgets = BudgetsRepository(this.holder);
    lookups = LookupsRepository(this.holder);
    entries = EntriesRepository(this.holder, clock: this.clock);
    shortcuts = ShortcutsRepository(this.holder, clock: this.clock);
    drafts = DraftsRepository(this.holder, clock: this.clock);
    notificationRules = NotificationRulesRepository(
      this.holder,
      clock: this.clock,
    );
  }

  /// Whether the connection check also does the 90-day read for the "most
  /// used" order and the note suggestions.
  bool withUsageSeed = false;

  final FakeSure sure;
  final MemorySecretStore store;
  final DateTime Function() clock;
  final SafeLogger log = SafeLogger();
  final DatabaseHolder holder;

  /// Android's scheduler and notification shade (the background check, issue #17).
  final FakeScheduler scheduler = FakeScheduler();
  final FakeNotifier notifier = FakeNotifier();

  /// The phone's unlock prompt and the window flag (the app lock, M9).
  final FakeAuthenticator authenticator = FakeAuthenticator();
  final FakeScreenPrivacy screenPrivacy = FakeScreenPrivacy();
  final FakeBootClock bootClock = FakeBootClock();

  late final SettingsRepository settings;
  late final PreferencesRepository preferences;
  late final AccountsRepository accounts;
  late final FamilySettingsRepository family;
  late final CategoriesRepository categories;
  late final BudgetsRepository budgets;
  late final LookupsRepository lookups;
  late final EntriesRepository entries;
  late final ShortcutsRepository shortcuts;
  late final DraftsRepository drafts;
  late final NotificationRulesRepository notificationRules;

  /// The fake Android notification listener (Q25).
  final FakeNotificationReader notificationReader = FakeNotificationReader();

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
        LookupsSync(api, lookups, logger: log, clock: clock),
        // The 90-day read is one more request to the transaction list, which
        // many tests count. Only the tests about it switch it on.
        withUsageSeed
            ? UsageSeed(
                api,
                accounts,
                categories,
                lookups,
                entries,
                logger: log,
                clock: clock,
              )
            : null,
      ),
      logger: log,
      clock: clock,
    );
  }

  /// How long after an upload the accounts are read again. Tests that look at
  /// the balance wait for it with a fake clock.
  Duration balanceRefreshDelay = const Duration(seconds: 10);

  MerchantCreator newMerchantCreator() => MerchantCreator(
    sure.client(logger: log),
    entries,
    lookups,
    logger: log,
    clock: clock,
  );

  TagCreator newTagCreator() => TagCreator(
    sure.client(logger: log),
    entries,
    lookups,
    logger: log,
    clock: clock,
  );

  EntryUploader newUploader() {
    final api = sure.client(logger: log);
    return EntryUploader(
      api,
      entries,
      AccountsSync(api, accounts, family, logger: log, clock: clock),
      newMerchantCreator(),
      newTagCreator(),
      logger: log,
      clock: clock,
      balanceRefreshDelay: balanceRefreshDelay,
    );
  }

  /// The delays of the in-session retries (plan 6.3). Short in tests.
  List<Duration> retryDelays = const [
    Duration(seconds: 10),
    Duration(seconds: 30),
    Duration(minutes: 2),
  ];

  /// The sync controller made by the last [newEntries] call.
  SyncController? sync;

  SyncController newSync(ConnectionController connection) {
    final uploader = newUploader();
    final api = sure.client(logger: log);
    final created = SyncController(
      connection,
      entries,
      QueueSync(
        entries,
        accounts,
        categories,
        lookups,
        uploader,
        EntryChangeUploader(
          api,
          entries,
          uploader,
          newMerchantCreator(),
          newTagCreator(),
          logger: log,
          clock: clock,
        ),
        logger: log,
      ),
      uploader,
      TransactionsSync(
        api,
        accounts,
        family,
        entries,
        logger: log,
        clock: clock,
      ),
      budgets: BudgetsSync(api, budgets, logger: log, clock: clock),
      logger: log,
      clock: clock,
      retryDelays: retryDelays,
    );
    sync = created;
    return created;
  }

  EntriesController newEntries(ConnectionController connection) =>
      EntriesController(
        entries,
        categories,
        family,
        holder,
        newSync(connection),
        budgets: budgets,
        logger: log,
        clock: clock,
      );

  LookupsController newLookups() => LookupsController(lookups, holder, entries);

  ShortcutsController newShortcuts() => ShortcutsController(shortcuts, holder);

  DraftsController newDrafts() =>
      DraftsController(drafts, holder, entriesChanges: entries);

  NotificationReaderController newNotificationReader(
    AccountsController accounts,
  ) => NotificationReaderController(
    notificationReader,
    notificationRules,
    drafts,
    settings,
    currencyOfAccount: (id) => accounts.accountById(id)?.currency,
    familyCurrency: () => accounts.familyCurrency,
    log: log,
  );

  AccountsController newAccounts() =>
      AccountsController(accounts, family, holder, preferences: preferences);

  BackgroundController newBackground() => BackgroundController(
    BackgroundRepository(settings),
    scheduler,
    notifier,
    logger: log,
  );

  LockController newLock() => LockController(
    preferences,
    authenticator,
    screenPrivacy,
    clock: bootClock,
    logger: log,
  );

  Future<void> dispose() async {
    sync?.dispose();
    await holder.close();
  }
}

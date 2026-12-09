import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/app/app.dart';
import 'package:sure_companion/app/app_info.dart';
import 'package:sure_companion/data/db/database_holder.dart';
import 'package:sure_companion/data/repo/accounts_repository.dart';
import 'package:sure_companion/data/repo/diagnostics_repository.dart';
import 'package:sure_companion/security/safe_logger.dart';
import 'package:sure_companion/state/accounts_controller.dart';
import 'package:sure_companion/state/background_controller.dart';
import 'package:sure_companion/state/connection_controller.dart';
import 'package:sure_companion/state/diagnostics_persister.dart';
import 'package:sure_companion/state/drafts_controller.dart';
import 'package:sure_companion/state/notification_reader_controller.dart';
import 'package:sure_companion/state/entries_controller.dart';
import 'package:sure_companion/state/lock_controller.dart';
import 'package:sure_companion/state/lookups_controller.dart';
import 'package:sure_companion/state/shortcuts_controller.dart';
import 'package:sure_companion/state/sync_controller.dart';
import 'package:sure_companion/state/widget_launch_controller.dart';
import 'package:sure_companion/state/widget_sync_controller.dart';
import 'package:sure_companion/domain/widget_snapshot.dart';

import 'app_env.dart';
import 'fake_home_widgets.dart';
import 'fake_sure.dart';
import 'memory_secret_store.dart';

const testAppInfo = AppInfo(
  version: '0.1.0',
  buildNumber: '7',
  buildTime: null,
);

/// The whole app on a fake Sure server, an in-memory secure storage and an
/// in-memory database.
class AppHarness {
  AppHarness({
    FakeSure? sure,
    MemorySecretStore? store,
    DateTime Function()? clock,
    DatabaseHolder? holder,
    WidgetLaunchAction? widgetStart,
  }) : env = AppEnv(sure: sure, store: store, clock: clock, holder: holder) {
    homeWidgets.initialAction = widgetStart;
  }

  final AppEnv env;

  /// The fake Android side of the home-screen widgets (issue #30).
  final FakeHomeWidgets homeWidgets = FakeHomeWidgets();

  FakeSure get sure => env.sure;
  MemorySecretStore get store => env.store;
  SafeLogger get log => env.log;
  AccountsRepository get accountsRepo => env.accounts;

  late ConnectionController controller;
  late AccountsController accounts;
  late EntriesController entries;
  late LookupsController lookups;
  late ShortcutsController shortcuts;
  late SyncController sync;
  late LockController lock;
  late BackgroundController background;
  late DraftsController drafts;
  late NotificationReaderController notificationReader;

  /// Saves and reloads the log like the real app does (issue #96). Not started:
  /// no timer and no lifecycle hook, only what "Copy diagnostics" asks for.
  late DiagnosticsPersister diagnostics;

  /// The kind of every shortcut picture the widget sync drew, in order.
  final List<WidgetTileKind> renderedTiles = [];

  /// The draft counts the drafts button was drawn for (issue #57).
  final List<int> renderedDraftCounts = [];
  late WidgetLaunchController widgetLaunch;
  late WidgetSyncController widgetSync;

  /// Starts the app like a new process would: reads the stored settings.
  Future<void> start(
    WidgetTester tester, {
    Size size = const Size(400, 1200),
    double textScale = 1,
    Brightness phone = Brightness.dark,
  }) async {
    // A tall screen by default, so nothing needs scrolling in tests.
    // [size] is in dp (logical pixels).
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    // The app follows the phone's light or dark mode (issue #88). The tests
    // use a dark phone unless they say otherwise.
    tester.platformDispatcher.platformBrightnessTestValue = phone;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    controller = env.newConnection();
    accounts = env.newAccounts();
    entries = env.newEntries(controller);
    lookups = env.newLookups();
    shortcuts = env.newShortcuts();
    sync = env.sync!;
    lock = env.newLock();
    background = env.newBackground();
    drafts = env.newDrafts();
    notificationReader = env.newNotificationReader(accounts);
    diagnostics = DiagnosticsPersister(
      env.log,
      DiagnosticsRepository(env.holder),
    );
    addTearDown(notificationReader.dispose);
    widgetLaunch = WidgetLaunchController(homeWidgets);
    widgetSync = WidgetSyncController(
      homeWidgets,
      accounts,
      shortcuts,
      entries,
      lookups,
      drafts,
      lock,
      (shortcut) async {
        renderedTiles.add(shortcut.tile);
        return Uint8List.fromList([1, 2, 3]);
      },
      (count) async {
        renderedDraftCounts.add(count);
        return Uint8List.fromList([4, 5, 6]);
      },
      Duration.zero,
    );
    // A fresh app, not an update of an earlier one (it would keep its routes).
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(
      SureCompanionApp(
        appInfo: Future.value(testAppInfo),
        connection: controller,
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
        logger: env.log,
        diagnostics: diagnostics,
      ),
    );
    await lock.load();
    await background.load();
    await controller.load();
    // Like main(): when the connection check is over, waiting entries are sent
    // and the month is downloaded.
    await sync.syncNow(download: true);
    await accounts.load();
    await entries.load();
    await lookups.load();
    await shortcuts.load();
    await drafts.load();
    await notificationReader.start();
    widgetSync.start();
    await widgetLaunch.start();
    await tester.pumpAndSettle();
  }
}

/// Pre-filled secure storage for "the owner already set the app up", in the
/// format M1 wrote it. The app imports it into the database on first start
/// (this doubles as a test of updating from M1).
Map<String, String> setUpStorage({
  List<String> addresses = const ['https://sure.example.ts.net'],
  bool allowUnencrypted = false,
  String key = testKey,
}) => {
  'server_settings':
      '{"addresses":[${addresses.map((a) => '"$a"').join(',')}],'
      '"allowUnencrypted":$allowUnencrypted,"lastWorking":null}',
  'family': '{"id":"$familyId","name":"Test Family"}',
  'api_key': key,
};

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../security/safe_logger.dart';
import '../state/accounts_controller.dart';
import '../state/background_controller.dart';
import '../state/connection_controller.dart';
import '../state/diagnostics_persister.dart';
import '../state/drafts_controller.dart';
import '../state/entries_controller.dart';
import '../state/lock_controller.dart';
import '../state/lookups_controller.dart';
import '../state/notification_reader_controller.dart';
import '../state/shortcuts_controller.dart';
import '../state/sync_controller.dart';
import '../state/widget_launch_controller.dart';
import '../ui/app_gate.dart';
import '../ui/lock_gate.dart';
import '../ui/panes.dart';
import 'app_info.dart';
import 'theme.dart';

class SureCompanionApp extends StatelessWidget {
  const SureCompanionApp({
    super.key,
    required this.appInfo,
    required this.connection,
    required this.accounts,
    required this.entries,
    required this.lookups,
    required this.shortcuts,
    required this.sync,
    required this.lock,
    required this.widgetLaunch,
    required this.background,
    required this.drafts,
    required this.notificationReader,
    this.logger,
    this.diagnostics,
  });

  /// Loaded once at start; the About screen reads it.
  final Future<AppInfo> appInfo;

  /// Created in `main()`; the caller starts `load()`.
  final ConnectionController connection;

  /// Created in `main()`. Reads the local database and reloads by itself.
  final AccountsController accounts;

  /// Created in `main()`. Entries, categories and sending.
  final EntriesController entries;

  /// Created in `main()`. Tags, merchants, the category order and the earlier
  /// notes.
  final LookupsController lookups;

  /// Created in `main()`. The user's shortcuts (M8).
  final ShortcutsController shortcuts;

  /// Created in `main()`. Decides when waiting entries are sent.
  final SyncController sync;

  /// Created in `main()`. The app lock (M9); the caller starts `load()`.
  final LockController lock;

  /// Created in `main()`. What a home-screen widget asked for (issue #30).
  final WidgetLaunchController widgetLaunch;

  /// Created in `main()`. The switch for the background check (issue #17); the
  /// caller starts `load()`.
  final BackgroundController background;

  /// Created in `main()`. Unfinished entries kept on the phone (Q25).
  final DraftsController drafts;

  /// Created in `main()`. Payment notifications (Q25); the caller starts
  /// `start()`.
  final NotificationReaderController notificationReader;

  /// The safe logger whose events "Copy diagnostics" shows. The app-wide one
  /// unless a test hands in its own.
  final SafeLogger? logger;

  /// Created in `main()`. "Copy diagnostics" asks it to reload the saved events
  /// first, so the background check's events are in the text (issue #96). Null
  /// in tests that only look at the in-memory list.
  final DiagnosticsPersister? diagnostics;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ConnectionController>.value(value: connection),
        ChangeNotifierProvider<AccountsController>.value(value: accounts),
        ChangeNotifierProvider<EntriesController>.value(value: entries),
        ChangeNotifierProvider<LookupsController>.value(value: lookups),
        ChangeNotifierProvider<ShortcutsController>.value(value: shortcuts),
        ChangeNotifierProvider<DraftsController>.value(value: drafts),
        ChangeNotifierProvider<NotificationReaderController>.value(
          value: notificationReader,
        ),
        ChangeNotifierProvider<SyncController>.value(value: sync),
        ChangeNotifierProvider<LockController>.value(value: lock),
        ChangeNotifierProvider<BackgroundController>.value(value: background),
        ChangeNotifierProvider<WidgetLaunchController>.value(
          value: widgetLaunch,
        ),
        Provider<SafeLogger>.value(value: logger ?? SafeLogger.instance),
        Provider<DiagnosticsPersister?>.value(value: diagnostics),
      ],
      child: _PaneHost(
        builder: (panes) => MaterialApp(
          onGenerateTitle: (context) => AppLocalizations.of(context).appName,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          // The phone's light or dark mode (issue #88, owner's decision; it was
          // always dark), like the home-screen widgets.
          themeMode: ThemeMode.system,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          // Above the Navigator: while the app is locked nothing below is visible.
          // Two halves on a wide screen (issue #102): the scope sits between
          // the lock and the Navigator, and watches the Navigator's pages.
          navigatorObservers: [panes],
          builder: (context, child) => LockGate(
            child: PaneScope(
              controller: panes,
              child: child ?? const SizedBox(),
            ),
          ),
          // The first page is a pane page too (not the default page type), so
          // it stays still when a page opens beside it on a wide screen.
          onGenerateRoute: (settings) => PaneRoute<void>(
            settings: settings,
            panes: panes,
            builder: (_) => AppGate(appInfo: appInfo),
          ),
        ),
      ),
    );
  }
}

/// Owns the [PaneController] for as long as the app runs.
class _PaneHost extends StatefulWidget {
  const _PaneHost({required this.builder});

  final Widget Function(PaneController panes) builder;

  @override
  State<_PaneHost> createState() => _PaneHostState();
}

class _PaneHostState extends State<_PaneHost> {
  final _panes = PaneController();

  @override
  void dispose() {
    _panes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_panes);
}

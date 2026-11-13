import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/accounts_controller.dart';
import '../state/connection_controller.dart';
import '../state/entries_controller.dart';
import '../state/lookups_controller.dart';
import '../state/shortcuts_controller.dart';
import '../state/sync_controller.dart';
import '../ui/app_gate.dart';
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

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<ConnectionController>.value(value: connection),
        ChangeNotifierProvider<AccountsController>.value(value: accounts),
        ChangeNotifierProvider<EntriesController>.value(value: entries),
        ChangeNotifierProvider<LookupsController>.value(value: lookups),
        ChangeNotifierProvider<ShortcutsController>.value(value: shortcuts),
        ChangeNotifierProvider<SyncController>.value(value: sync),
      ],
      child: MaterialApp(
        onGenerateTitle: (context) => AppLocalizations.of(context).appName,
        theme: buildTheme(Brightness.light),
        darkTheme: buildTheme(Brightness.dark),
        // Dark by default (plan section 13). A setting for this may come later.
        themeMode: ThemeMode.dark,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: AppGate(appInfo: appInfo),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../l10n/app_localizations.dart';
import '../ui/home_screen.dart';
import 'app_info.dart';
import 'theme.dart';

class SureCompanionApp extends StatelessWidget {
  const SureCompanionApp({super.key, required this.appInfo});

  /// Loaded once at start; the About screen reads it.
  final Future<AppInfo> appInfo;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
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
      home: HomeScreen(appInfo: appInfo),
    );
  }
}

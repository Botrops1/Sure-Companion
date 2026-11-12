import 'package:flutter/material.dart';

import '../app/app_info.dart';
import '../l10n/app_localizations.dart';
import 'about_screen.dart';

/// Placeholder home for the M0 "foundations" build. Real content starts in M1/M2.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.appInfo});

  final Future<AppInfo> appInfo;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appName),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: l10n.aboutTooltip,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => AboutScreen(appInfo: appInfo),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.homeFoundationsTitle, style: textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                l10n.homeFoundationsBody,
                style: textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

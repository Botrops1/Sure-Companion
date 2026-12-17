import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/app_info.dart';
import '../l10n/app_localizations.dart';
import '../state/background_controller.dart';
import '../state/connection_controller.dart';
import '../state/sync_controller.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'panes.dart';
import 'server_setup_screen.dart';
import 'widget_launch_listener.dart';

/// Decides what to show at the root, and checks the connection again when the
/// app comes back to the foreground.
///
/// - no key stored: the first-run screen (addresses, then key)
/// - a key stored: the home screen, even offline, even when the server says
///   the key no longer works (nothing is hidden or deleted by that)
class AppGate extends StatefulWidget {
  const AppGate({super.key, required this.appInfo});

  final Future<AppInfo> appInfo;

  @override
  State<AppGate> createState() => _AppGateState();
}

class _AppGateState extends State<AppGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final sync = context.read<SyncController>();
    if (state == AppLifecycleState.resumed) {
      // The connection check is skipped if the last one was under 60 s ago.
      // Then everything that waits is sent (plan 6.1).
      unawaited(sync.appResumed());
      // A warning of the background check goes away when the user looks.
      unawaited(context.read<BackgroundController>().appResumed());
    } else if (state == AppLifecycleState.paused) {
      // No waiting timers in the background (plan 6.3).
      sync.appPaused();
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ConnectionController>();
    switch (controller.phase) {
      case ConnectionPhase.loading:
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      case ConnectionPhase.storageError:
        return _StorageErrorScreen(
          title: AppLocalizations.of(context).storageErrorTitle,
          body: AppLocalizations.of(context).storageErrorBody,
          onRetry: controller.load,
        );
      case ConnectionPhase.databaseError:
        return _StorageErrorScreen(
          title: AppLocalizations.of(context).databaseErrorTitle,
          body: AppLocalizations.of(context).databaseErrorBody,
          onRetry: controller.load,
        );
      case ConnectionPhase.noKey:
        return const ServerSetupScreen();
      default:
        // Wide screen (issue #102): home on the left, the history on the
        // right until something else is opened beside it.
        return PaneFrame(
          route: ModalRoute.of(context),
          right: const HistoryScreen(),
          child: WidgetLaunchListener(
            child: HomeScreen(appInfo: widget.appInfo),
          ),
        );
    }
  }
}

class _StorageErrorScreen extends StatelessWidget {
  const _StorageErrorScreen({
    required this.title,
    required this.body,
    required this.onRetry,
  });

  final String title;
  final String body;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.appName)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_outline,
                size: 40,
                color: theme.colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                body,
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: onRetry, child: Text(l10n.commonRetry)),
            ],
          ),
        ),
      ),
    );
  }
}

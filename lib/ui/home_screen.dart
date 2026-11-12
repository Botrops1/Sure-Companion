import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/app_info.dart';
import '../l10n/app_localizations.dart';
import '../state/connection_controller.dart';
import 'about_screen.dart';
import 'api_key_screen.dart';
import 'connection_settings_screen.dart';
import 'l10n_text.dart';

/// M1 home: only the connection status. Accounts arrive in M2.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.appInfo});

  final Future<AppInfo> appInfo;

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context)
          .push(MaterialPageRoute<void>(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = context.watch<ConnectionController>();
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.appName),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.homeSettingsTooltip,
            onPressed: () => _open(context, const ConnectionSettingsScreen()),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            tooltip: l10n.aboutTooltip,
            onPressed: () => _open(context, AboutScreen(appInfo: appInfo)),
          ),
        ],
      ),
      // Pull down = check again (plan 6.1: manual trigger).
      body: RefreshIndicator(
        onRefresh: () => controller.checkConnection(force: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            _StatusCard(
              controller: controller,
              onEnterKey: () => _open(context, const ApiKeyScreen()),
              onAddresses: () =>
                  _open(context, const ConnectionSettingsScreen()),
            ),
            const SizedBox(height: 24),
            Text(
              l10n.homeEmptyNote,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({
    required this.controller,
    required this.onEnterKey,
    required this.onAddresses,
  });

  final ConnectionController controller;
  final VoidCallback onEnterKey;
  final VoidCallback onAddresses;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    IconData icon = Icons.sync;
    Color? color;
    String title = l10n.homeChecking;
    final lines = <String>[];
    Widget? action;

    switch (controller.phase) {
      case ConnectionPhase.connected:
        icon = Icons.check_circle_outline;
        color = scheme.primary;
        title = l10n.homeConnected;
        final name = controller.familyName;
        if (name != null && name.isNotEmpty) lines.add(l10n.homeFamily(name));
        final active = controller.activeAddress;
        if (active != null) {
          lines.add(l10n.homeVia(addressKindVia(l10n, active.address.kind)));
        }
      case ConnectionPhase.offline:
        icon = Icons.cloud_off;
        title = l10n.homeOffline;
        lines.add(l10n.homeOfflineBody);
        final name = controller.familyName;
        if (name != null && name.isNotEmpty) lines.add(l10n.homeFamily(name));
      case ConnectionPhase.keyRejected:
        icon = Icons.key_off;
        color = scheme.error;
        title = l10n.homeKeyRejected;
        lines.add(l10n.homeKeyRejectedBody);
        action = FilledButton(
          onPressed: onEnterKey,
          child: Text(l10n.homeKeyEnterNew),
        );
      case ConnectionPhase.forbidden:
        icon = Icons.block;
        color = scheme.error;
        title = l10n.homeForbidden;
        lines.add(l10n.homeForbiddenBody);
        action = FilledButton(
          onPressed: onEnterKey,
          child: Text(l10n.homeKeyEnterNew),
        );
      case ConnectionPhase.rateLimited:
        icon = Icons.hourglass_bottom;
        color = scheme.error;
        title = l10n.homeRateLimited;
        lines.add(l10n.homeRateLimitedBody);
      case ConnectionPhase.wrongFamily:
        icon = Icons.warning_amber;
        color = scheme.error;
        title = l10n.homeWrongFamily;
        lines.add(l10n.homeWrongFamilyBody);
        action = FilledButton(
          onPressed: onAddresses,
          child: Text(l10n.homeServerAddresses),
        );
      case ConnectionPhase.serverProblem:
        icon = Icons.error_outline;
        color = scheme.error;
        title = l10n.homeServerProblem;
        lines.add(l10n.homeServerProblemBody);
        action = FilledButton(
          onPressed: onAddresses,
          child: Text(l10n.homeServerAddresses),
        );
      case ConnectionPhase.unchecked:
      case ConnectionPhase.loading:
      case ConnectionPhase.noKey:
      case ConnectionPhase.storageError:
        break;
    }

    final last = controller.lastCheckedAt;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (controller.isChecking)
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                else
                  Icon(icon, color: color),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    controller.isChecking &&
                            controller.phase == ConnectionPhase.unchecked
                        ? l10n.homeChecking
                        : title,
                    style: textTheme.titleMedium?.copyWith(color: color),
                  ),
                ),
              ],
            ),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(line, style: textTheme.bodyMedium),
              ),
            if (last != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  l10n.homeLastChecked(
                    MaterialLocalizations.of(context)
                        .formatTimeOfDay(TimeOfDay.fromDateTime(last)),
                  ),
                  style: textTheme.bodySmall,
                ),
              ),
            if (action != null)
              Padding(padding: const EdgeInsets.only(top: 12), child: action),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: controller.isChecking
                    ? null
                    : () => controller.checkConnection(force: true),
                child: Text(l10n.homeCheckAgain),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

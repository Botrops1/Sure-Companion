import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/connection_controller.dart';
import '../sync/connection_service.dart';
import 'api_key_screen.dart';
import 'sign_in_screen.dart';
import 'widgets/address_editor.dart';
import 'widgets/destructive.dart';
import 'widgets/page_padding.dart';
import 'widgets/section_heading.dart';

/// Addresses and key, reachable from the home screen. (The full settings
/// screen arrives in M9; this is the part M1 needs.)
class ConnectionSettingsScreen extends StatefulWidget {
  const ConnectionSettingsScreen({super.key});

  @override
  State<ConnectionSettingsScreen> createState() =>
      _ConnectionSettingsScreenState();
}

class _ConnectionSettingsScreenState extends State<ConnectionSettingsScreen> {
  late final ConnectionController _controller;
  late final List<String> _addressesAtOpen;
  late final Map<String, String> _pinsAtOpen;

  @override
  void initState() {
    super.initState();
    _controller = context.read<ConnectionController>();
    _addressesAtOpen = [..._controller.settings.addresses];
    _pinsAtOpen = {..._controller.settings.pins};
  }

  bool get _changed =>
      !mapEquals(_pinsAtOpen, _controller.settings.pins) ||
      _addressesAtOpen.join('\n') != _controller.settings.addresses.join('\n');

  Future<void> _remove() async {
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final login = _controller.usesLogin;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          login ? l10n.connectionSignOutTitle : l10n.connectionKeyRemoveTitle,
        ),
        content: Text(
          login ? l10n.connectionSignOutBody : l10n.connectionKeyRemoveBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            style: destructiveFilledStyle(context),
            onPressed: () => Navigator.pop(context, true),
            child: Text(
              login ? l10n.connectionSignOut : l10n.connectionKeyRemove,
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _controller.removeKey();
    // The app now shows the first-run screen underneath. Go back to it.
    navigator.popUntil((route) => route.isFirst);
  }

  Future<void> _refreshLogin() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final state = await _controller.refreshLoginNow();
    if (!mounted) return;
    // A message still showing from before (for example "Connected to …")
    // would make this one wait for its turn.
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(switch (state) {
          RefreshState.refreshed => l10n.connectionRefreshDone,
          RefreshState.rejected => l10n.connectionRefreshRejected,
          RefreshState.unreachable => l10n.connectionRefreshOffline,
        }),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final controller = context.watch<ConnectionController>();
    final login = controller.usesLogin;
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        // Addresses changed: look again which one to use.
        if (didPop && _changed) _controller.checkConnection(force: true);
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            login ? l10n.settingsServerTitleLogin : l10n.connectionTitle,
          ),
        ),
        body: ListView(
          padding: pagePadding(context, const EdgeInsets.all(16)),
          children: [
            const AddressEditor(),
            const Divider(height: 40),
            SectionHeading(
              login ? l10n.connectionLoginSection : l10n.connectionKeySection,
            ),
            const SizedBox(height: 4),
            if (controller.hasKey)
              Text(
                login ? l10n.connectionLoginStored : l10n.connectionKeyStored,
                style: theme.textTheme.bodyMedium,
              ),
            if (login) ...[
              const SizedBox(height: 4),
              Text(l10n.connectionLoginNote, style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                if (login) ...[
                  FilledButton.tonal(
                    onPressed: _refreshLogin,
                    child: Text(l10n.connectionRefreshLogin),
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const SignInScreen(),
                      ),
                    ),
                    child: Text(l10n.connectionSignInAgain),
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ApiKeyScreen(),
                      ),
                    ),
                    child: Text(l10n.connectionUseKeyInstead),
                  ),
                  OutlinedButton(
                    style: destructiveOutlinedStyle(context),
                    onPressed: _remove,
                    child: Text(l10n.connectionSignOut),
                  ),
                ] else ...[
                  FilledButton.tonal(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const ApiKeyScreen(),
                      ),
                    ),
                    child: Text(l10n.connectionKeyReplace),
                  ),
                  OutlinedButton(
                    style: destructiveOutlinedStyle(context),
                    onPressed: _remove,
                    child: Text(l10n.connectionKeyRemove),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

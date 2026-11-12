import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/connection_controller.dart';
import 'api_key_screen.dart';
import 'widgets/address_editor.dart';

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
  late final bool _allowAtOpen;

  @override
  void initState() {
    super.initState();
    _controller = context.read<ConnectionController>();
    _addressesAtOpen = [..._controller.settings.addresses];
    _allowAtOpen = _controller.settings.allowUnencrypted;
  }

  bool get _changed =>
      _allowAtOpen != _controller.settings.allowUnencrypted ||
      _addressesAtOpen.join('\n') != _controller.settings.addresses.join('\n');

  Future<void> _remove() async {
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.connectionKeyRemoveTitle),
        content: Text(l10n.connectionKeyRemoveBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.connectionKeyRemove),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _controller.removeKey();
    // The app now shows the first-run screen underneath. Go back to it.
    navigator.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        // Addresses changed: look again which one to use.
        if (didPop && _changed) _controller.checkConnection(force: true);
      },
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.connectionTitle)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const AddressEditor(),
            const Divider(height: 40),
            Text(l10n.connectionKeySection, style: theme.textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(l10n.connectionKeyStored, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                FilledButton.tonal(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ApiKeyScreen(),
                    ),
                  ),
                  child: Text(l10n.connectionKeyReplace),
                ),
                OutlinedButton(
                  onPressed: _remove,
                  child: Text(l10n.connectionKeyRemove),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

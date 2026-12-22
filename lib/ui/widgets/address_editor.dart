import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../domain/probe_result.dart';
import '../../domain/server_address.dart';
import '../../l10n/app_localizations.dart';
import '../../state/connection_controller.dart';
import '../l10n_text.dart';
import 'destructive.dart';
import 'section_heading.dart';

enum _TestState { testing, reachable, notReachable, untrusted }

/// The list of server addresses (add, test, reorder, remove). "Test" also
/// offers to trust a server's own certificate after the user compared its
/// fingerprint (plan 9.2). Used on the first-run screen and in the connection
/// settings.
class AddressEditor extends StatefulWidget {
  const AddressEditor({super.key});

  @override
  State<AddressEditor> createState() => _AddressEditorState();
}

class _AddressEditorState extends State<AddressEditor> {
  final _field = TextEditingController();
  String? _error;

  /// Test results by address text, only for this visit to the screen.
  final Map<String, _TestState> _tests = {};

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _add(ConnectionController controller) async {
    final l10n = AppLocalizations.of(context);
    final reason = await controller.addAddress(_field.text);
    if (!mounted) return;
    setState(() {
      _error = reason == null ? null : addressRejectionText(l10n, reason);
      if (reason == null) _field.clear();
    });
  }

  Future<void> _test(ConnectionController controller, int index) async {
    final text = controller.settings.addresses[index];
    setState(() => _tests[text] = _TestState.testing);
    final result = await controller.testAddress(index);
    if (!mounted) return;
    setState(
      () => _tests[text] = switch (result.outcome) {
        ProbeOutcome.reachable => _TestState.reachable,
        ProbeOutcome.unreachable => _TestState.notReachable,
        ProbeOutcome.untrustedCertificate => _TestState.untrusted,
      },
    );
    final fingerprint = result.fingerprint;
    if (fingerprint == null) return;

    final changed = controller.settings.pins.containsKey(text);
    final trust = await showDialog<bool>(
      context: context,
      builder: (context) =>
          _TrustDialog(fingerprint: fingerprint, changed: changed),
    );
    if (trust != true || !mounted) return;
    // The list may have changed while the dialog was open.
    final now = controller.settings.addresses.indexOf(text);
    if (now < 0) return;
    await controller.trustCertificate(now, fingerprint);
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).certificateTrusted),
        ),
      );
    await _test(controller, now);
  }

  Future<void> _remove(ConnectionController controller, String text) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructive(
      context,
      title: l10n.addressRemoveConfirmTitle,
      body: l10n.addressRemoveConfirmBody,
      action: l10n.addressRemove,
    );
    if (!confirmed) return;
    // The list may have changed while the dialog was open.
    final now = controller.settings.addresses.indexOf(text);
    if (now >= 0) await controller.removeAddress(now);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final controller = context.watch<ConnectionController>();
    final settings = controller.settings;
    final checks = settings.checks;
    final full = settings.addresses.length >= ServerAddress.maxAddresses;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeading(l10n.addressesHeading),
        const SizedBox(height: 8),
        for (var i = 0; i < settings.addresses.length; i++)
          _AddressCard(
            index: i,
            text: settings.addresses[i],
            address: checks[i].address,
            isFirst: i == 0,
            isLast: i == settings.addresses.length - 1,
            test: _tests[settings.addresses[i]],
            onTest: () => _test(controller, i),
            onMove: (delta) => controller.moveAddress(i, delta),
            onRemove: () => _remove(controller, settings.addresses[i]),
          ),
        const SizedBox(height: 8),
        if (full)
          Text(
            l10n.addressLimit(ServerAddress.maxAddresses),
            style: theme.textTheme.bodyMedium,
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: TextField(
                  controller: _field,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  enableSuggestions: false,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _add(controller),
                  decoration: InputDecoration(
                    labelText: l10n.addressFieldLabel,
                    hintText: l10n.addressFieldHint,
                    errorText: _error,
                    errorMaxLines: 4,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: FilledButton.tonal(
                  onPressed: () => _add(controller),
                  child: Text(l10n.addressAdd),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _AddressCard extends StatelessWidget {
  const _AddressCard({
    required this.index,
    required this.text,
    required this.address,
    required this.isFirst,
    required this.isLast,
    required this.test,
    required this.onTest,
    required this.onMove,
    required this.onRemove,
  });

  final int index;
  final String text;

  /// `null` when the address no longer passes the rule (an old `http://` one).
  final ServerAddress? address;
  final bool isFirst;
  final bool isLast;
  final _TestState? test;
  final VoidCallback onTest;
  final ValueChanged<int> onMove;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final blocked = address == null;

    String status;
    Color? statusColor;
    if (blocked) {
      status = l10n.addressBlocked;
      statusColor = theme.colorScheme.error;
    } else {
      switch (test) {
        case _TestState.testing:
          status = l10n.addressTesting;
        case _TestState.reachable:
          status = l10n.addressReachable;
          statusColor = AppColors.of(context).online;
        case _TestState.notReachable:
          status = l10n.addressNotReachable;
          statusColor = theme.colorScheme.error;
        case _TestState.untrusted:
          status = l10n.addressCertificateUntrusted;
          statusColor = theme.colorScheme.error;
        case null:
          status = addressKindLabel(l10n, address!.kind);
      }
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${index + 1}.  $text', style: theme.textTheme.bodyLarge),
            const SizedBox(height: 2),
            Text(
              status,
              style: theme.textTheme.bodyMedium?.copyWith(color: statusColor),
            ),
            Row(
              children: [
                TextButton(
                  onPressed: blocked || test == _TestState.testing
                      ? null
                      : onTest,
                  child: Text(l10n.addressTest),
                ),
                const Spacer(),
                IconButton(
                  tooltip: l10n.addressMoveUp,
                  icon: const Icon(Icons.arrow_upward),
                  onPressed: isFirst ? null : () => onMove(-1),
                ),
                IconButton(
                  tooltip: l10n.addressMoveDown,
                  icon: const Icon(Icons.arrow_downward),
                  onPressed: isLast ? null : () => onMove(1),
                ),
                IconButton(
                  tooltip: l10n.addressRemove,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: onRemove,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Shows a server certificate's fingerprint and asks whether to trust it.
/// Pops `true` for "trust".
class _TrustDialog extends StatelessWidget {
  const _TrustDialog({required this.fingerprint, required this.changed});

  final String fingerprint;

  /// Another certificate was trusted for this address before.
  final bool changed;

  /// Four lines of eight pairs, easier to compare than one long line.
  String get _grouped {
    final pairs = fingerprint.split(':');
    return [
      for (var i = 0; i < pairs.length; i += 8)
        pairs.sublist(i, (i + 8).clamp(0, pairs.length)).join(':'),
    ].join('\n');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return AlertDialog(
      title: Text(
        changed ? l10n.certificateChangedTitle : l10n.certificateTrustTitle,
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              changed ? l10n.certificateChangedBody : l10n.certificateTrustBody,
            ),
            const SizedBox(height: 12),
            Text(l10n.certificateCompare, style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            SelectableText(
              _grouped,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontFamily: 'monospace',
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l10n.commonCancel),
        ),
        changed
            ? OutlinedButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.certificateTrustNew),
              )
            : FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(l10n.certificateTrust),
              ),
      ],
    );
  }
}

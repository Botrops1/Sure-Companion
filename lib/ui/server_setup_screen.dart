import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/connection_controller.dart';
import 'api_key_screen.dart';
import 'widgets/address_editor.dart';
import 'widgets/page_padding.dart';

/// First-run screen (plan section 13, screen 1): add the server addresses,
/// test them, then continue to the key. Shown whenever no key is stored.
class ServerSetupScreen extends StatelessWidget {
  const ServerSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final controller = context.watch<ConnectionController>();
    final canContinue = controller.settings.checks.any((c) => c.isOk);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.setupTitle)),
      body: ListView(
        padding: pagePadding(context, const EdgeInsets.all(16)),
        children: [
          Text(l10n.setupIntro, style: theme.textTheme.bodyLarge),
          const SizedBox(height: 20),
          const AddressEditor(),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: canContinue
                ? () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const ApiKeyScreen(),
                    ),
                  )
                : null,
            child: Text(l10n.setupContinue),
          ),
          if (!canContinue)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                l10n.setupNeedAddress,
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/account.dart';
import '../l10n/app_localizations.dart';
import '../state/accounts_controller.dart';
import '../state/connection_controller.dart';
import 'l10n_text.dart';
import 'widgets/destructive.dart';
import 'widgets/page_padding.dart';
import 'widgets/section_heading.dart';

/// Add accounts to the app, choose which of them the home screen lists (the
/// eye), remove them (the red minus) and drag them into order (plan 13,
/// screen 10, issue #42). Only offered kinds can be added (decision Q17).
class AccountsSetupScreen extends StatelessWidget {
  const AccountsSetupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final accounts = context.watch<AccountsController>();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.accountsTitle)),
      body: ListView(
        padding: pagePadding(context, const EdgeInsets.all(16)),
        children: [
          if (!accounts.hasDownloadedAccounts)
            _NothingDownloaded(
              connection: context.watch<ConnectionController>(),
            )
          else ...[
            _Heading(l10n.accountsAddedHeading),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(l10n.accountsAddedIntro, style: textTheme.bodySmall),
            ),
            if (accounts.added.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  l10n.accountsAddedEmpty,
                  style: textTheme.bodyMedium,
                ),
              )
            else
              ReorderableListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                itemCount: accounts.added.length,
                onReorderItem: accounts.reorder,
                itemBuilder: (context, index) {
                  final account = accounts.added[index];
                  return _AddedTile(
                    key: ValueKey(account.id),
                    account: account,
                    index: index,
                    onToggleHome: () =>
                        accounts.setOnHome(account.id, !account.showOnHome),
                    onRemove: () async {
                      final confirmed = await confirmDestructive(
                        context,
                        title: l10n.accountsRemoveConfirmTitle,
                        body: l10n.accountsRemoveConfirmBody,
                        action: l10n.accountsRemoveConfirm,
                      );
                      if (confirmed) await accounts.remove(account.id);
                    },
                  );
                },
              ),
            const SizedBox(height: 16),
            _Heading(l10n.accountsOtherHeading),
            if (accounts.available.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  l10n.accountsOtherEmpty,
                  style: textTheme.bodyMedium,
                ),
              )
            else
              for (final account in accounts.available)
                _OtherTile(
                  account: account,
                  onAdd: () => accounts.add(account.id),
                ),
          ],
          const SizedBox(height: 16),
          Text(l10n.accountsHiddenNote, style: textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: SectionHeading(text),
  );
}

String _subtitle(AppLocalizations l10n, Account account) {
  final kind = accountKindLabel(l10n, account.accountType);
  return kind == null
      ? account.currency
      : l10n.accountsSubtitle(account.currency, kind);
}

class _AddedTile extends StatelessWidget {
  const _AddedTile({
    super.key,
    required this.account,
    required this.index,
    required this.onToggleHome,
    required this.onRemove,
  });

  final Account account;
  final int index;
  final VoidCallback onToggleHome;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Card(
      // A gap to the next card in the list (cards have no margin, U5).
      margin: const EdgeInsets.only(bottom: 8),
      child: Column(
        children: [
          ListTile(
            title: Text(account.name),
            subtitle: account.isGone
                ? Text(l10n.accountsGone, style: TextStyle(color: scheme.error))
                : Text(_subtitle(l10n, account)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: Icon(Icons.remove_circle_outline, color: scheme.error),
                  tooltip: l10n.accountsRemove(account.name),
                  onPressed: onRemove,
                ),
                ReorderableDragStartListener(
                  index: index,
                  child: Tooltip(
                    message: l10n.commonDragHandle,
                    child: const SizedBox(
                      width: 48,
                      height: 48,
                      child: Icon(Icons.drag_handle),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Listed on the home screen or not: a switch on its own line, so
          // the name has room and the choice says what it does (issue #87,
          // U27; it was an eye icon). A screen reader names the account.
          Semantics(
            label: l10n.accountsOnHomeFor(account.name),
            excludeSemantics: true,
            toggled: account.showOnHome,
            onTap: onToggleHome,
            child: SwitchListTile(
              key: ValueKey('on-home-${account.id}'),
              dense: true,
              title: Text(l10n.accountsOnHome),
              value: account.showOnHome,
              onChanged: (_) => onToggleHome(),
            ),
          ),
        ],
      ),
    );
  }
}

class _OtherTile extends StatelessWidget {
  const _OtherTile({required this.account, required this.onAdd});

  final Account account;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Card(
      // A gap to the next card in the list (cards have no margin, U5).
      margin: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        // Read out as "Add <name> to the app", not just the name.
        label: l10n.accountsAdd(account.name),
        button: true,
        excludeSemantics: true,
        onTap: onAdd,
        child: ListTile(
          title: Text(account.name),
          subtitle: Text(_subtitle(l10n, account)),
          trailing: Icon(
            Icons.add_circle_outline,
            color: Theme.of(context).colorScheme.primary,
          ),
          onTap: onAdd,
        ),
      ),
    );
  }
}

/// Shown when no account has been downloaded yet (first start, or offline
/// from the very beginning).
class _NothingDownloaded extends StatelessWidget {
  const _NothingDownloaded({required this.connection});

  final ConnectionController connection;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Card(
      // A gap to the next card in the list (cards have no margin, U5).
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.accountsNoneLoadedTitle, style: textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(l10n.accountsNoneLoadedBody, style: textTheme.bodyMedium),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: connection.isChecking
                  ? null
                  : () => connection.checkConnection(force: true),
              child: connection.isChecking
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Text(l10n.accountsDownload),
            ),
          ],
        ),
      ),
    );
  }
}

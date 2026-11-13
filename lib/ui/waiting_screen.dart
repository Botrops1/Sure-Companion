import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/entry.dart';
import '../domain/money.dart';
import '../l10n/app_localizations.dart';
import '../state/accounts_controller.dart';
import '../state/entries_controller.dart';
import '../state/sync_controller.dart';
import 'entry_actions.dart';
import 'home_screen.dart' show ElapsedText;
import 'l10n_text.dart';

/// Plan 13, screen 8: every entry the server does not have yet, with its state
/// and the reason in plain words, and "try again". Nothing here is deleted by
/// the app (plan 6.4 rule 6). Editing and deleting come with M5.
class WaitingScreen extends StatelessWidget {
  const WaitingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final entries = context.watch<EntriesController>();
    final sync = context.watch<SyncController>();
    final list = entries.notSynced;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.waitingTitle)),
      body: list.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.check_circle_outline, size: 40),
                    const SizedBox(height: 12),
                    Text(
                      l10n.waitingEmpty,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Text(l10n.waitingEmptyBody, textAlign: TextAlign.center),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: [
                Text(l10n.waitingIntro),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton(
                    onPressed: sync.isSyncing ? null : sync.syncNow,
                    child: Text(
                      sync.isSyncing ? l10n.waitingSending : l10n.waitingTryNow,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                for (final entry in list) _EntryCard(entry: entry),
                const SizedBox(height: 8),
                Text(
                  l10n.waitingLaterNote,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry});

  final Entry entry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accounts = context.watch<AccountsController>();
    final entries = context.watch<EntriesController>();

    final accountName =
        accounts.accountName(entry.accountId) ?? l10n.waitingUnknownAccount;
    final categoryName = entries.categoryLabel(entry.categoryId);
    final amount = accounts.money.format(
      Money(entry.signedCents, entry.currency),
    );
    final since = entry.unsyncedSince ?? entry.createdAt;
    final red = entry.needsAttention;
    // Only an entry that stopped with a problem that may go away by itself can
    // be tried again. One that needs a decision (changed in the web app, gone
    // account or category, ...) is opened with a tap.
    final needsDecision =
        entry.needsAttention && EntryError.needsResolving(entry.lastError);
    final canTryAgain = entry.needsAttention && !needsDecision;
    // An entry that is being deleted (or whose delete ran into trouble) has
    // nothing left to change.
    final tappable = entry.canEdit || needsDecision;

    return Card(
      margin: const EdgeInsets.only(top: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: tappable ? () => openEntry(context, entry) : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(entry.name, style: textTheme.titleMedium),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    amount,
                    style: textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: entry.isIncome ? scheme.primary : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                [
                  accountName,
                  categoryName ?? l10n.waitingUnknownCategory,
                  entry.date,
                ].join(' · '),
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              ElapsedText(
                since: since,
                now: entries.now,
                builder: (d) => l10n.waitingUnsyncedFor(durationText(l10n, d)),
                style: textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    red ? Icons.error_outline : Icons.schedule,
                    size: 20,
                    color: red ? scheme.error : null,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      entryStatusText(l10n, entry),
                      style: textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
              if (canTryAgain)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: OutlinedButton(
                    onPressed: () => entries.retryProblem(entry.localId),
                    child: Text(l10n.waitingTryAgain),
                  ),
                ),
              if (tappable)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    needsDecision
                        ? l10n.waitingTapToDecide
                        : l10n.waitingTapToChange,
                    style: textTheme.bodySmall?.copyWith(color: scheme.primary),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

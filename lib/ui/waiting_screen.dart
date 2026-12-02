import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/date_period.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/sure_date_format.dart';
import '../domain/transfer.dart';
import '../l10n/app_localizations.dart';
import '../state/accounts_controller.dart';
import '../state/entries_controller.dart';
import '../state/sync_controller.dart';
import 'entry_actions.dart';
import 'home_screen.dart' show ElapsedText;
import 'l10n_text.dart';
import 'widgets/bottom_actions.dart';
import 'amount_colors.dart';
import 'widgets/category_avatar.dart';
import 'widgets/entry_row.dart';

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
    final list = entries.notSyncedItems;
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
          : SafeArea(
              child: WithBottomActions(
                // "Try sending now" is pinned at the bottom, full width
                // (issue #87, U8).
                actions: BottomActions(
                  primary: FilledButton(
                    onPressed: sync.isSyncing ? null : sync.syncNow,
                    child: Text(
                      sync.isSyncing ? l10n.waitingSending : l10n.waitingTryNow,
                    ),
                  ),
                ),
                content: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                  children: [
                    Text(l10n.waitingIntro),
                    const SizedBox(height: 8),
                    // Each card says what a tap does; no second hint under the
                    // list (issue #86, U7).
                    for (final item in list)
                      _EntryCard(entry: item.entry, transfer: item.transfer),
                  ],
                ),
              ),
            ),
    );
  }
}

/// One entry, or one transfer (shown as one card: its status is the one of the
/// half that has a problem, else the one that waits).
class _EntryCard extends StatelessWidget {
  const _EntryCard({this.entry, this.transfer});

  final Entry? entry;
  final Transfer? transfer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accounts = context.watch<AccountsController>();
    final entries = context.watch<EntriesController>();

    final transfer = this.transfer;
    final entry = transfer?.focus ?? this.entry!;
    String nameOf(Entry? half) => half == null
        ? '?'
        : accounts.accountName(half.accountId) ?? l10n.waitingUnknownAccount;
    final accountName = nameOf(entry);
    final categoryName = entries.categoryLabel(entry.categoryId);
    final category = entries.categoryById(entry.categoryId);
    // The family's date format, like the history (issue #86, U1).
    final day = parseIsoDate(entry.date);
    final date = day == null
        ? entry.date
        : formatSureDate(day, entries.dateFormat);
    final amount = transfer == null
        ? accounts.money.format(Money(entry.signedCents, entry.currency))
        : accounts.money.format(Money(transfer.amountCents, transfer.currency));
    final since =
        transfer?.unsyncedSince ?? entry.unsyncedSince ?? entry.createdAt;
    final red = entry.needsAttention;
    // Only an entry that stopped with a problem that may go away by itself can
    // be tried again. One that needs a decision (changed in the web app, gone
    // account or category, ...) is opened with a tap.
    final needsDecision =
        entry.needsAttention && EntryError.needsResolving(entry.lastError);
    final canTryAgain = entry.needsAttention && !needsDecision;
    // An entry that is being deleted (or whose delete ran into trouble) has
    // nothing left to change.
    final tappable = transfer == null
        ? entry.canEdit || needsDecision
        // A transfer with one half left opens a dialog that offers to delete it.
        : (entry.canEdit && (transfer.canEdit || !transfer.complete)) ||
              needsDecision;

    return Card(
      margin: const EdgeInsets.only(top: 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: tappable ? () => openEntry(context, entry) : null,
        child: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // The same row as in the history (issue #87, U7), with a badge
              // for waiting or a problem. The card's own tap opens the entry.
              EntryRow(
                avatar: transfer != null
                    ? TransferAvatar(
                        color: amountColor(context, AmountKind.transfer),
                      )
                    : (category == null
                          ? const PlainEntryAvatar()
                          : CategoryAvatar(category, size: entryAvatarSize)),
                title: Text(
                  transfer == null
                      ? entry.name
                      : l10n.entryTransferTitle(
                          nameOf(transfer.out),
                          nameOf(transfer.into),
                        ),
                  style: textTheme.bodyLarge,
                ),
                lines: [
                  transfer != null
                      ? date
                      : [
                          accountName,
                          categoryName ?? l10n.waitingUnknownCategory,
                          date,
                        ].join(' · '),
                ],
                badge: red ? EntryBadge.attention : EntryBadge.waiting,
                amount: amount,
                amountColor: amountColor(
                  context,
                  transfer != null
                      ? AmountKind.transfer
                      : (entry.isIncome
                            ? AmountKind.income
                            : AmountKind.expense),
                ),
              ),
              // The details line up with the title, right of the icon.
              Padding(
                padding: EdgeInsets.fromLTRB(
                  showEntryAvatar(context) ? 16 + entryAvatarSize + 12 : 16,
                  0,
                  16,
                  12,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ElapsedText(
                      since: since,
                      now: entries.now,
                      builder: (d) =>
                          l10n.waitingUnsyncedFor(durationText(l10n, d)),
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
                          style: textTheme.bodySmall?.copyWith(
                            color: scheme.primary,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

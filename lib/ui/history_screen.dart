import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:provider/provider.dart';

import '../domain/date_period.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/sure_date_format.dart';
import '../l10n/app_localizations.dart';
import '../state/accounts_controller.dart';
import '../state/entries_controller.dart';
import 'entry_actions.dart';
import 'home_screen.dart' show ElapsedText;
import 'l10n_text.dart';

/// Plan 13, screen 7: the current month (the family's month start day), newest
/// day first, filtered by account. Entries that are not on the server yet say
/// so and how long they have been waiting. Tap an entry to change it, swipe it
/// away to delete it (both ask or confirm first).
///
/// It reads only the phone's database (plan 3.1); pulling down checks the
/// connection, sends what waits and downloads the month again.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  /// The account chosen in the filter, or null for all.
  String? _accountFilter;

  /// Entries the user just swiped away. They are hidden at once; the list
  /// catches up when the database has been read again.
  final Set<String> _dismissed = {};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final entries = context.watch<EntriesController>();
    final accounts = context.watch<AccountsController>();
    final period = entries.period;

    final filterAccounts = accounts.shown;
    final filter = filterAccounts.any((a) => a.id == _accountFilter)
        ? _accountFilter
        : null;
    final visible = [
      for (final e in entries.history)
        if (!_dismissed.contains(e.localId) &&
            (filter == null || e.accountId == filter))
          e,
    ];

    return Scaffold(
      appBar: AppBar(title: Text(l10n.historyTitle)),
      body: Column(
        children: [
          // In the body, not in the app bar: with large text it grows.
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                l10n.homeHistoryBody(
                  _day(period.start, entries.dateFormat),
                  _day(period.end, entries.dateFormat),
                ),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            ),
          ),
          if (filterAccounts.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              // A Wrap, not a sideways list: every account is visible at once,
              // and with large text the chips move to another line.
              child: Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: Text(l10n.historyAllAccounts),
                      selected: filter == null,
                      onSelected: (_) => setState(() => _accountFilter = null),
                    ),
                    for (final account in filterAccounts)
                      ChoiceChip(
                        label: Text(account.name),
                        selected: filter == account.id,
                        onSelected: (_) =>
                            setState(() => _accountFilter = account.id),
                      ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: entries.refresh,
              child: visible.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(24),
                      children: [
                        const SizedBox(height: 48),
                        Icon(
                          Icons.receipt_long_outlined,
                          size: 40,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.historyEmpty,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.historyEmptyBody,
                          textAlign: TextAlign.center,
                        ),
                      ],
                    )
                  : _EntryList(
                      entries: visible,
                      onDeleted: (id) => setState(() => _dismissed.add(id)),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  /// A stored `yyyy-MM-dd` in the family's date format.
  static String _day(String iso, String pattern) {
    final date = parseIsoDate(iso);
    return date == null ? iso : formatSureDate(date, pattern);
  }
}

/// The entries grouped by day, newest first.
class _EntryList extends StatelessWidget {
  const _EntryList({required this.entries, required this.onDeleted});

  final List<Entry> entries;
  final void Function(String localId) onDeleted;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<EntriesController>();
    final textTheme = Theme.of(context).textTheme;

    // Headers and entries in one flat list, so the list can be built lazily.
    final rows = <Object>[];
    String? currentDay;
    for (final entry in entries) {
      if (entry.date != currentDay) {
        currentDay = entry.date;
        rows.add(currentDay);
      }
      rows.add(entry);
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: rows.length,
      itemBuilder: (context, index) {
        final row = rows[index];
        if (row is String) {
          final date = parseIsoDate(row);
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Semantics(
              header: true,
              child: Text(
                date == null
                    ? row
                    : formatSureDate(date, controller.dateFormat),
                style: textTheme.titleSmall,
              ),
            ),
          );
        }
        return _EntryTile(entry: row as Entry, onDeleted: onDeleted);
      },
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({required this.entry, required this.onDeleted});

  final Entry entry;
  final void Function(String localId) onDeleted;

  Future<bool> _confirm(BuildContext context) async {
    final confirmed = await confirmDelete(context, entry);
    if (confirmed && context.mounted) {
      onDeleted(entry.localId);
      // `deleteEntryAndTell` takes what it needs from the context before it
      // waits for anything.
      unawaited(deleteEntryAndTell(context, entry));
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final accounts = context.watch<AccountsController>();
    final entries = context.watch<EntriesController>();

    final accountName =
        accounts.accountName(entry.accountId) ?? l10n.waitingUnknownAccount;
    final categoryName =
        entries.categoryLabel(entry.categoryId) ?? l10n.waitingUnknownCategory;
    final amount = accounts.money.format(
      Money(entry.signedCents, entry.currency),
    );

    // A second line says what is special about this entry.
    Widget? status;
    if (entry.needsAttention) {
      status = Text(
        l10n.historyAttentionTag,
        style: textTheme.bodySmall?.copyWith(
          color: scheme.error,
          fontWeight: FontWeight.w600,
        ),
      );
    } else if (entry.isWaiting) {
      status = ElapsedText(
        since: entry.unsyncedSince ?? entry.createdAt,
        now: entries.now,
        builder: (d) => l10n.historyWaitingTag(durationText(l10n, d)),
        style: textTheme.bodySmall,
      );
    } else if (entry.isReadOnly) {
      status = Text(
        entry.readOnlyReason == EntryReadOnly.webTransfer
            ? l10n.historyReadOnlyTransferTag
            : l10n.historyReadOnlySplitTag,
        style: textTheme.bodySmall,
      );
    }

    // Not a ListTile: with large text the amount would take the room of the
    // description. The text gets the space; the amount keeps its size as long as
    // it fits in 45% of the row and only an extreme one shrinks.
    final tile = InkWell(
      onTap: () => openEntry(context, entry),
      child: MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.name, style: textTheme.bodyLarge),
                      Text(
                        '$accountName · $categoryName',
                        style: textTheme.bodySmall,
                      ),
                      ?status,
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * 0.45,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      amount,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: entry.isIncome ? scheme.primary : null,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    // Entries that are only shown cannot be deleted, so they cannot be swiped.
    if (!entry.canEdit) return tile;
    return Semantics(
      // The swipe cannot be used with a screen reader: offer it as an action.
      customSemanticsActions: {
        CustomSemanticsAction(label: l10n.entryDelete): () => _confirm(context),
      },
      child: Dismissible(
        key: ValueKey('history-${entry.localId}'),
        direction: DismissDirection.endToStart,
        confirmDismiss: (_) => _confirm(context),
        background: Container(
          color: scheme.errorContainer,
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 24),
          child: Icon(Icons.delete_outline, color: scheme.onErrorContainer),
        ),
        child: tile,
      ),
    );
  }
}

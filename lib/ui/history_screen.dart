import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:provider/provider.dart';

import '../domain/date_period.dart';
import '../domain/entry.dart';
import '../domain/history_filter.dart';
import '../domain/money.dart';
import '../domain/sure_date_format.dart';
import '../domain/transfer.dart';
import '../l10n/app_localizations.dart';
import '../state/accounts_controller.dart';
import '../state/entries_controller.dart';
import '../state/history_names.dart';
import '../state/lookups_controller.dart';
import '../state/sync_controller.dart' show OlderResult;
import 'amount_colors.dart';
import 'entry_actions.dart';
import 'history_filter_screen.dart';
import 'home_screen.dart' show ElapsedText;
import 'l10n_text.dart';
import 'widgets/category_avatar.dart';

/// Plan 13, screen 7: the current month (the family's month start day), newest
/// day first. Search, filters and sorting (issue #50, decision Q26) work on the
/// months loaded. Entries that are not on the server yet say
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
  /// What the user filtered by (issue #50). Kept while the screen is open only.
  HistoryFilter _filter = HistoryFilter.none;
  HistorySort _sort = HistorySort.newest;
  final _search = TextEditingController();

  /// Entries the user just swiped away. They are hidden at once; the list
  /// catches up when the database has been read again.
  final Set<String> _dismissed = {};

  /// "Load older" is running.
  bool _loadingOlder = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _setFilter(HistoryFilter filter) {
    setState(() => _filter = filter);
    if (_search.text != filter.text) _search.text = filter.text;
  }

  Future<void> _openFilters() async {
    final entries = context.read<EntriesController>();
    final accounts = context.read<AccountsController>();
    final names = ScreenHistoryNames(
      accounts,
      entries,
      context.read<LookupsController>(),
    );
    final choices = historyChoices(entries.historyItems, names);
    final currency = entries.historyItems.isNotEmpty
        ? (entries.historyItems.first.entry ??
                  entries.historyItems.first.transfer!.first)
              .currency
        : (accounts.added.firstOrNull?.currency ?? 'EUR');
    final result = await Navigator.of(context).push<HistoryFilter>(
      MaterialPageRoute(
        builder: (_) => HistoryFilterScreen(
          initial: _filter,
          options: HistoryFilterOptions(
            accounts: [
              for (final a in accounts.added) HistoryChoice(a.id, a.name),
            ],
            categories: choices.categories,
            merchants: choices.merchants,
            tags: choices.tags,
            currency: currency,
            money: accounts.money,
            dateFormat: entries.dateFormat,
          ),
        ),
      ),
    );
    if (result != null && mounted) _setFilter(result);
  }

  Future<void> _loadOlder() async {
    final entries = context.read<EntriesController>();
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _loadingOlder = true);
    final result = await entries.loadOlder();
    if (!mounted) return;
    setState(() => _loadingOlder = false);
    final text = switch (result) {
      OlderResult.loaded => null,
      OlderResult.empty => l10n.historyOlderEmpty,
      OlderResult.offline => l10n.historyOlderOffline,
      OlderResult.problem => l10n.historyOlderProblem,
      OlderResult.noAccounts => l10n.historyOlderNoAccounts,
    };
    if (text != null) {
      // Replace an earlier message instead of queueing behind it.
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(text)));
    }
  }

  Widget _loadOlderButton(BuildContext context, EntriesController entries) {
    final l10n = AppLocalizations.of(context);
    if (!entries.canLoadOlder) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: OutlinedButton.icon(
        key: const ValueKey('history-load-older'),
        onPressed: _loadingOlder ? null : _loadOlder,
        icon: const Icon(Icons.history),
        label: Text(
          _loadingOlder ? l10n.historyLoadingOlder : l10n.historyLoadOlder,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final entries = context.watch<EntriesController>();
    final accounts = context.watch<AccountsController>();
    final period = entries.historyPeriod;

    final names = ScreenHistoryNames(
      accounts,
      entries,
      context.watch<LookupsController>(),
    );
    final filtered = _filter.apply(
      entries.historyItems,
      names,
      today: entries.now(),
      current: period,
    );
    final visible = [
      for (final item in sortHistory(filtered, _sort))
        if (!item.localIds.any(_dismissed.contains)) item,
    ];
    final anyEntries = entries.historyItems.isNotEmpty;
    final byDay = _sort == HistorySort.newest || _sort == HistorySort.oldest;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.historyTitle),
        actions: [
          PopupMenuButton<HistorySort>(
            key: const ValueKey('history-sort'),
            icon: const Icon(Icons.swap_vert),
            tooltip: l10n.historySortButton,
            initialValue: _sort,
            onSelected: (sort) => setState(() => _sort = sort),
            itemBuilder: (_) => [
              for (final (sort, label) in [
                (HistorySort.newest, l10n.historySortNewest),
                (HistorySort.oldest, l10n.historySortOldest),
                (HistorySort.largest, l10n.historySortLargest),
                (HistorySort.smallest, l10n.historySortSmallest),
              ])
                CheckedPopupMenuItem(
                  value: sort,
                  checked: _sort == sort,
                  child: Text(label),
                ),
            ],
          ),
        ],
      ),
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
          _searchRow(context),
          _activeChips(context, accounts, names),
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
                          anyEntries && _filter.isActive
                              ? l10n.historyNoMatch
                              : l10n.historyEmpty,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          anyEntries && _filter.isActive
                              ? l10n.historyNoMatchBody
                              : l10n.historyEmptyBody,
                          textAlign: TextAlign.center,
                        ),
                        if (anyEntries && _filter.isActive)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: Center(
                              child: TextButton(
                                key: const ValueKey('history-clear-filters'),
                                onPressed: () => _setFilter(HistoryFilter.none),
                                child: Text(l10n.historyClearFilters),
                              ),
                            ),
                          ),
                        _loadOlderButton(context, entries),
                      ],
                    )
                  : _EntryList(
                      items: visible,
                      byDay: byDay,
                      onDeleted: (ids) =>
                          setState(() => _dismissed.addAll(ids)),
                      footer: _loadOlderButton(context, entries),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _searchRow(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final count = _filter.activeCount - (_filter.hasText ? 1 : 0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: const ValueKey('history-search'),
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: l10n.historySearchHint,
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _filter.hasText
                    ? IconButton(
                        tooltip: l10n.historySearchClear,
                        icon: const Icon(Icons.close),
                        onPressed: () => _setFilter(_filter.copyWith(text: '')),
                      )
                    : null,
              ),
              onChanged: (text) =>
                  setState(() => _filter = _filter.copyWith(text: text)),
            ),
          ),
          IconButton(
            key: const ValueKey('history-filters'),
            tooltip: count == 0
                ? l10n.historyFilterButton
                : l10n.historyFilterButtonCount(count),
            icon: Badge(
              isLabelVisible: count > 0,
              label: Text('$count'),
              child: const Icon(Icons.filter_list),
            ),
            onPressed: _openFilters,
          ),
        ],
      ),
    );
  }

  /// One removable chip per restriction that is on (the search box shows its
  /// own text), and a way to clear them all.
  Widget _activeChips(
    BuildContext context,
    AccountsController accounts,
    HistoryNames names,
  ) {
    final l10n = AppLocalizations.of(context);
    final entries = context.read<EntriesController>();
    final f = _filter;
    final currency = entries.historyItems.isEmpty
        ? (accounts.added.firstOrNull?.currency ?? 'EUR')
        : (entries.historyItems.first.entry ??
                  entries.historyItems.first.transfer!.first)
              .currency;
    String cents(int value) => accounts.money.format(Money(value, currency));
    final chips = <(String, HistoryFilter)>[
      if (f.accountIds.isNotEmpty)
        (
          l10n.historyChipAccounts(f.accountIds.length),
          f.copyWith(accountIds: <String>{}),
        ),
      if (f.categoryIds.isNotEmpty)
        (
          l10n.historyChipCategories(f.categoryIds.length),
          f.copyWith(categoryIds: <String>{}),
        ),
      if (f.merchantIds.isNotEmpty)
        (
          l10n.historyChipMerchants(f.merchantIds.length),
          f.copyWith(merchantIds: <String>{}),
        ),
      if (f.tagIds.isNotEmpty)
        (l10n.historyChipTags(f.tagIds.length), f.copyWith(tagIds: <String>{})),
      if (f.kind != null)
        (
          switch (f.kind!) {
            HistoryKind.expense => l10n.historyFilterTypeExpense,
            HistoryKind.income => l10n.historyFilterTypeIncome,
            HistoryKind.transfer => l10n.historyFilterTypeTransfer,
          },
          f.copyWith(kind: null),
        ),
      if (f.hasDates)
        (
          _periodLabel(l10n, f, entries.dateFormat),
          f.copyWith(dates: DatePreset.any, customStart: null, customEnd: null),
        ),
      if (f.hasAmount)
        (
          f.minCents != null && f.maxCents != null
              ? l10n.historyChipBetween(cents(f.minCents!), cents(f.maxCents!))
              : f.minCents != null
              ? l10n.historyChipFrom(cents(f.minCents!))
              : l10n.historyChipUpTo(cents(f.maxCents!)),
          f.copyWith(minCents: null, maxCents: null),
        ),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: 8,
          children: [
            for (final (label, without) in chips)
              InputChip(
                label: Text(label),
                deleteButtonTooltipMessage: l10n.historyChipRemove(label),
                onPressed: _openFilters,
                onDeleted: () => _setFilter(without),
              ),
            TextButton(
              key: const ValueKey('history-clear-chips'),
              onPressed: () => _setFilter(HistoryFilter.none),
              child: Text(l10n.historyClearFilters),
            ),
          ],
        ),
      ),
    );
  }

  static String _periodLabel(
    AppLocalizations l10n,
    HistoryFilter f,
    String pattern,
  ) {
    switch (f.dates) {
      case DatePreset.any:
        return l10n.historyPeriodAny;
      case DatePreset.last7:
        return l10n.historyPeriodLast7;
      case DatePreset.last30:
        return l10n.historyPeriodLast30;
      case DatePreset.thisPeriod:
        return l10n.historyPeriodThis;
      case DatePreset.lastPeriod:
        return l10n.historyPeriodLast;
      case DatePreset.custom:
        final from = f.customStart == null
            ? '…'
            : _day(f.customStart!, pattern);
        final to = f.customEnd == null ? '…' : _day(f.customEnd!, pattern);
        return '$from – $to';
    }
  }

  /// A stored `yyyy-MM-dd` in the family's date format.
  static String _day(String iso, String pattern) {
    final date = parseIsoDate(iso);
    return date == null ? iso : formatSureDate(date, pattern);
  }
}

/// The entries grouped by day, newest first.
class _EntryList extends StatelessWidget {
  const _EntryList({
    required this.items,
    required this.byDay,
    required this.onDeleted,
    required this.footer,
  });

  final List<ListItem> items;

  /// Days as headers (sorted by date). Sorted by amount the list is flat and
  /// each line says its own date.
  final bool byDay;

  /// Under the last entry: the "Load older" button.
  final Widget footer;
  final void Function(Iterable<String> localIds) onDeleted;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<EntriesController>();
    final textTheme = Theme.of(context).textTheme;

    // Headers and entries in one flat list, so the list can be built lazily.
    final rows = <Object>[];
    String? currentDay;
    for (final item in items) {
      if (byDay && item.date != currentDay) {
        currentDay = item.date;
        rows.add(currentDay);
      }
      rows.add(item);
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: rows.length + 1,
      itemBuilder: (context, index) {
        if (index == rows.length) return footer;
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
        final item = row as ListItem;
        final transfer = item.transfer;
        return transfer != null
            ? _TransferTile(
                transfer: transfer,
                onDeleted: onDeleted,
                showDate: !byDay,
              )
            : _EntryTile(
                entry: item.entry!,
                onDeleted: onDeleted,
                showDate: !byDay,
              );
      },
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    required this.entry,
    required this.onDeleted,
    this.showDate = false,
  });

  final Entry entry;

  /// The date is written in the line (when the list has no day headers).
  final bool showDate;
  final void Function(Iterable<String> localIds) onDeleted;

  Future<bool> _confirm(BuildContext context) async {
    final confirmed = await confirmDelete(context, entry);
    if (confirmed && context.mounted) {
      onDeleted([entry.localId]);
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
    final lines = entry.splitLines;
    // A split names every part with its amount: "Gifts 30,00 € + Household
    // 20,50 €".
    final categoryName = lines == null
        ? entries.categoryLabel(entry.categoryId) ?? l10n.waitingUnknownCategory
        : [
            for (final line in lines)
              '${entries.categoryLabel(line.categoryId) ?? l10n.waitingUnknownCategory} '
                  '${accounts.money.format(Money(line.cents, entry.currency))}',
          ].join(' + ');
    final amount = accounts.money.format(
      Money(entry.signedCents, entry.currency),
    );
    final category = entries.categoryById(entry.categoryId);
    // Issue #59: with a note, the note is the big line and the merchant moves
    // to the small line; without one the name already is the merchant's.
    final merchantName = historyMerchantLine(
      entryName: entry.name,
      merchantName:
          context
              .watch<LookupsController>()
              .merchantById(entry.merchantId)
              ?.name ??
          entry.newMerchantName,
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
      status = Text(switch (entry.readOnlyReason) {
        EntryReadOnly.webTransfer => l10n.historyReadOnlyTransferTag,
        EntryReadOnly.older => l10n.historyReadOnlyOlderTag,
        _ => l10n.historyReadOnlySplitTag,
      }, style: textTheme.bodySmall);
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
                // The category's colour and icon (issue #29). The name is
                // still written in the second line.
                if (_showAvatar(context))
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: category == null
                        ? const _NoCategoryAvatar()
                        : CategoryAvatar(category, size: _avatarSize),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.name, style: textTheme.bodyLarge),
                      Text(
                        [
                          if (showDate) _dayOf(entry.date, entries.dateFormat),
                          ?merchantName,
                          accountName,
                          categoryName,
                        ].join(' · '),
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
                        color: amountColor(
                          context,
                          entry.isIncome
                              ? AmountKind.income
                              : AmountKind.expense,
                        ),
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
    // MergeSemantics: one element for a screen reader, read as the entry's
    // text, with "open" and the delete action on it (without the merge the
    // swipe wrapper hid the text from the tappable element).
    return MergeSemantics(
      child: Semantics(
        // The swipe cannot be used with a screen reader: offer it as an action.
        customSemanticsActions: {
          CustomSemanticsAction(label: l10n.entryDelete): () =>
              _confirm(context),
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
      ),
    );
  }
}

/// A transfer: its two halves in one line (M7). Tap to change it, swipe to
/// delete both halves.
class _TransferTile extends StatelessWidget {
  const _TransferTile({
    required this.transfer,
    required this.onDeleted,
    this.showDate = false,
  });

  final Transfer transfer;
  final bool showDate;
  final void Function(Iterable<String> localIds) onDeleted;

  Future<bool> _confirm(BuildContext context) async {
    final focus = transfer.focus;
    final confirmed = await confirmDelete(context, focus);
    if (confirmed && context.mounted) {
      onDeleted(transfer.halves.map((h) => h.localId));
      unawaited(deleteEntryAndTell(context, focus));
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

    String nameOf(Entry? half) => half == null
        ? '?'
        : accounts.accountName(half.accountId) ?? l10n.waitingUnknownAccount;
    final from = nameOf(transfer.out);
    final to = nameOf(transfer.into);
    final title = l10n.entryTransferTitle(from, to);
    final note = transfer.typedNote(
      fromName: transfer.out == null ? null : from,
      toName: transfer.into == null ? null : to,
    );
    final amount = accounts.money.format(
      Money(transfer.amountCents, transfer.currency),
    );

    Widget? status;
    if (transfer.needsAttention) {
      status = Text(
        l10n.historyAttentionTag,
        style: textTheme.bodySmall?.copyWith(
          color: scheme.error,
          fontWeight: FontWeight.w600,
        ),
      );
    } else if (transfer.isWaiting) {
      status = ElapsedText(
        since: transfer.unsyncedSince,
        now: entries.now,
        builder: (d) => l10n.historyWaitingTag(durationText(l10n, d)),
        style: textTheme.bodySmall,
      );
    } else if (!transfer.complete) {
      status = Text(l10n.entryTransferOneHalfTitle, style: textTheme.bodySmall);
    }

    final tile = InkWell(
      onTap: () => openEntry(context, transfer.focus),
      child: MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_showAvatar(context))
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: _TransferAvatar(
                      color: amountColor(context, AmountKind.transfer),
                    ),
                  ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        label: l10n.entryTransferSemantics(from, to),
                        excludeSemantics: true,
                        child: Text(title, style: textTheme.bodyLarge),
                      ),
                      if (showDate)
                        Text(
                          _dayOf(transfer.date, entries.dateFormat),
                          style: textTheme.bodySmall,
                        ),
                      if (note != null) Text(note, style: textTheme.bodySmall),
                      ?status,
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth * 0.4,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    // Money only moves between two of your accounts: blue,
                    // neither white (expense) nor green (income).
                    child: Text(
                      amount,
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: amountColor(context, AmountKind.transfer),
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

    // A split or web transfer is never part of a transfer made here, but a
    // half may be held read-only for another reason: then it is only shown.
    if (transfer.halves.any((h) => h.isReadOnly)) return tile;
    return MergeSemantics(
      child: Semantics(
        customSemanticsActions: {
          CustomSemanticsAction(label: l10n.entryDelete): () =>
              _confirm(context),
        },
        child: Dismissible(
          key: ValueKey('history-transfer-${transfer.groupId}'),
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
      ),
    );
  }
}

/// A stored `yyyy-MM-dd` in the family's date format.
String _dayOf(String iso, String pattern) {
  final date = parseIsoDate(iso);
  return date == null ? iso : formatSureDate(date, pattern);
}

/// The size of the round tile in front of an entry.
const double _avatarSize = 36;

/// At the largest text sizes the tile would take the room of the description
/// (it would wrap letter by letter on a small phone), so it is left out then.
/// The category is still named in the second line.
bool _showAvatar(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(1) < 1.5;

/// The tile of an entry without a category (or one the phone does not know):
/// grey, so the rows still line up.
class _NoCategoryAvatar extends StatelessWidget {
  const _NoCategoryAvatar();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: Container(
        width: _avatarSize,
        height: _avatarSize,
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.category_outlined,
          size: _avatarSize * 0.55,
          color: scheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// The tile of a transfer: the same round shape as a category, in blue, with
/// the two arrows.
class _TransferAvatar extends StatelessWidget {
  const _TransferAvatar({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Container(
        width: _avatarSize,
        height: _avatarSize,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(
          Icons.swap_horiz,
          size: _avatarSize * 0.55,
          color: onColor(color),
        ),
      ),
    );
  }
}

/// The merchant to write in the small line of a history row (issue #59): only
/// when the big line is a note, that is, when it is not the merchant's own name.
String? historyMerchantLine({
  required String entryName,
  required String? merchantName,
}) {
  final merchant = merchantName?.trim();
  if (merchant == null || merchant.isEmpty) return null;
  if (entryName.trim().toLowerCase() == merchant.toLowerCase()) return null;
  return merchant;
}

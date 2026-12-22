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
import 'l10n_text.dart';
import 'widgets/category_avatar.dart';
import 'widgets/entry_row.dart';
import 'panes.dart';
import 'time_text.dart';
import 'widgets/page_padding.dart';

/// Plan 13, screen 7: the current month (the family's month start day), newest
/// day first. Search, filters and sorting (issue #50, decision Q26) work on the
/// months loaded. Entries that are not on the server yet say
/// so and how long they have been waiting. Tap an entry to change it, swipe it
/// away to delete it (both ask or confirm first).
///
/// It reads only the phone's database (plan 3.1); pulling down checks the
/// connection, sends what waits and downloads the month again.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    this.initialFilter = HistoryFilter.none,
    this.initialSort = HistorySort.newest,
  });

  /// Where the list starts. Used when the history moves from the home
  /// screen's right half to a page of its own on a wide screen (issue #102),
  /// so the user's filter and order stay.
  final HistoryFilter initialFilter;
  final HistorySort initialSort;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  /// What the user filtered by (issue #50). Kept while the screen is open only.
  late HistoryFilter _filter = widget.initialFilter;
  late HistorySort _sort = widget.initialSort;
  late final _search = TextEditingController(text: widget.initialFilter.text);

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
      // "This month" is the calendar month, not every month kept.
      current: entries.historyMonth,
    );
    final visible = [
      for (final item in sortHistory(filtered, _sort))
        if (!item.localIds.any(_dismissed.contains)) item,
    ];
    final anyEntries = entries.historyItems.isNotEmpty;
    final byDay = _sort == HistorySort.newest || _sort == HistorySort.oldest;

    // On a wide screen, an entry opened from here moves the history to the
    // left half (issue #102); this makes that page, with the same filter.
    return PaneShiftSource(
      build: () => HistoryScreen(initialFilter: _filter, initialSort: _sort),
      child: Scaffold(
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
                // The months shown, by name (issue #88: calendar months).
                child: Semantics(
                  header: true,
                  child: Text(
                    monthRangeTitle(period),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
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
                        padding: pagePadding(context, const EdgeInsets.all(24)),
                        children: [
                          const SizedBox(height: 48),
                          Icon(
                            Icons.receipt_long_outlined,
                            size: 40,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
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
                                  onPressed: () =>
                                      _setFilter(HistoryFilter.none),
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
            // Not the red of Material's badge: red is kept for problems.
            icon: Badge(
              isLabelVisible: count > 0,
              backgroundColor: Theme.of(context).colorScheme.primary,
              textColor: Theme.of(context).colorScheme.onPrimary,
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

/// The entries grouped by day, newest first. Since issue #101 in Sure's
/// style: each day is a grey rounded box with a small header (the day, a dot,
/// the number of lines, and the day's total on the right), and its entries sit
/// on a card inside the box.
class _EntryList extends StatelessWidget {
  const _EntryList({
    required this.items,
    required this.byDay,
    required this.onDeleted,
    required this.footer,
  });

  final List<ListItem> items;

  /// Days as headers (sorted by date). Sorted by amount the list is one box
  /// without a header and each line says its own date.
  final bool byDay;

  /// Under the last entry: the "Load older" button.
  final Widget footer;
  final void Function(Iterable<String> localIds) onDeleted;

  @override
  Widget build(BuildContext context) {
    // Headers and entries in one flat list, so the list can be built lazily.
    // Each row knows its place in its box, to draw its part of the box.
    final rows = <_Row>[];
    var start = 0;
    while (start < items.length) {
      var end = start + 1;
      if (byDay) {
        while (end < items.length && items[end].date == items[start].date) {
          end++;
        }
      } else {
        end = items.length;
      }
      final day = items.sublist(start, end);
      if (byDay) rows.add(_Row.header(day));
      for (var k = 0; k < day.length; k++) {
        rows.add(
          _Row.item(
            day[k],
            first: k == 0,
            last: k == day.length - 1,
            boxTop: !byDay && k == 0,
          ),
        );
      }
      start = end;
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: pagePadding(context, const EdgeInsets.only(top: 8, bottom: 24)),
      itemCount: rows.length + 1,
      itemBuilder: (context, index) {
        if (index == rows.length) return footer;
        final row = rows[index];
        final header = row.header;
        if (header != null) return _DayHeader(header);
        final item = row.item!;
        final transfer = item.transfer;
        final tile = transfer != null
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
        return _BoxPart(
          first: row.first,
          last: row.last,
          boxTop: row.boxTop,
          child: tile,
        );
      },
    );
  }
}

/// A row of [_EntryList]: a day's header or one line of that day.
class _Row {
  _Row.header(List<ListItem> this.header)
    : item = null,
      first = false,
      last = false,
      boxTop = false;
  _Row.item(
    ListItem this.item, {
    required this.first,
    required this.last,
    required this.boxTop,
  }) : header = null;

  final List<ListItem>? header;
  final ListItem? item;

  /// The first and the last line on the card of its day.
  final bool first;
  final bool last;

  /// The line starts the box (no header above it: the list sorted by amount).
  final bool boxTop;
}

/// The outer corners of a day's box and the inner corners of its card.
const double _boxRadius = 14;
const double _cardRadius = 10;
const double _boxInset = 4;
const double _sideMargin = 12;

/// One line's part of a day's box: the grey box at the sides and, around the
/// line, the card. The first line rounds the card's top, the last its bottom
/// and the box's, and leaves a gap to the next day.
class _BoxPart extends StatelessWidget {
  const _BoxPart({
    required this.first,
    required this.last,
    required this.boxTop,
    required this.child,
  });

  final bool first;
  final bool last;
  final bool boxTop;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const outer = Radius.circular(_boxRadius);
    const inner = Radius.circular(_cardRadius);
    return Padding(
      padding: EdgeInsets.fromLTRB(_sideMargin, 0, _sideMargin, last ? 12 : 0),
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.vertical(
            top: boxTop ? outer : Radius.zero,
            bottom: last ? outer : Radius.zero,
          ),
        ),
        padding: EdgeInsets.fromLTRB(
          _boxInset,
          boxTop ? _boxInset : 0,
          _boxInset,
          last ? _boxInset : 0,
        ),
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: scheme.surfaceContainer,
            borderRadius: BorderRadius.vertical(
              top: first ? inner : Radius.zero,
              bottom: last ? inner : Radius.zero,
            ),
          ),
          // A hairline between the lines of a day, as in Sure.
          foregroundDecoration: first
              ? null
              : BoxDecoration(
                  border: Border(
                    top: BorderSide(color: scheme.outlineVariant, width: 0.5),
                  ),
                ),
          child: child,
        ),
      ),
    );
  }
}

/// The top of a day's box: "TODAY · 3" and the day's total on the right
/// (issue #101; the day names since issue #88: "Today", "Yesterday",
/// "Mon 16.11."). A screen reader hears it as one heading in normal case.
class _DayHeader extends StatelessWidget {
  const _DayHeader(this.items);

  final List<ListItem> items;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<EntriesController>();
    final money = context.watch<AccountsController>().money;
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final iso = items.first.date;
    final date = parseIsoDate(iso);
    final day = date == null
        ? iso
        : dayHeader(
            date,
            controller.now(),
            dateFormat: controller.dateFormat,
            todayText: l10n.entryDateToday,
            yesterdayText: l10n.entryDateYesterday,
          );
    final totals = [
      for (final MapEntry(key: currency, value: cents) in dayTotals(
        items,
      ).entries)
        money.format(Money(cents, currency)),
    ].join(' · ');
    final style = theme.textTheme.labelMedium?.copyWith(
      color: scheme.onSurfaceVariant,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.4,
    );
    final spoken = [
      l10n.historyDayHeading(day, items.length),
      if (totals.isNotEmpty) l10n.historyDayTotal(totals),
    ].join(', ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _sideMargin),
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surfaceContainerHighest,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(_boxRadius),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
        child: Semantics(
          header: true,
          label: spoken,
          excludeSemantics: true,
          // Wrap, not Row: with large text the total moves under the day.
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            children: [
              Text('${day.toUpperCase()} · ${items.length}', style: style),
              if (totals.isNotEmpty)
                Text(totals, key: ValueKey('day-total-$iso'), style: style),
            ],
          ),
        ),
      ),
    );
  }
}

class _EntryTile extends StatelessWidget {
  const _EntryTile({
    this.swipe = true,
    required this.entry,
    required this.onDeleted,
    this.showDate = false,
  });

  final Entry entry;

  /// The date is written in the line (when the list has no day headers).
  final bool showDate;

  /// Swipe to delete (the history); not on the home screen's recent entries.
  final bool swipe;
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

    // What is special about this entry: a problem or a read-only reason is a
    // line of its own; waiting is a clock badge on the icon (issue #87, U24).
    Widget? status;
    EntryBadge? badge;
    ({DateTime since, DateTime Function() now, String Function(Duration) text})?
    elapsed;
    if (entry.needsAttention) {
      badge = EntryBadge.attention;
      status = Text(
        l10n.historyAttentionTag,
        style: textTheme.bodySmall?.copyWith(
          color: scheme.error,
          fontWeight: FontWeight.w600,
        ),
      );
    } else if (entry.isWaiting) {
      badge = EntryBadge.waiting;
      elapsed = (
        since: entry.unsyncedSince ?? entry.createdAt,
        now: entries.now,
        text: (d) => l10n.historyWaitingTag(durationText(l10n, d)),
      );
    } else if (entry.isReadOnly) {
      status = Text(switch (entry.readOnlyReason) {
        EntryReadOnly.webTransfer => l10n.historyReadOnlyTransferTag,
        EntryReadOnly.older => l10n.historyReadOnlyOlderTag,
        _ => l10n.historyReadOnlySplitTag,
      }, style: textTheme.bodySmall);
    }

    final tile = EntryRow(
      onTap: () => openEntry(context, entry),
      // The category's colour and icon (issue #29). The name is still written
      // in the second line.
      avatar: category == null
          ? const PlainEntryAvatar()
          : CategoryAvatar(category, size: entryAvatarSize),
      title: Text(entry.name, style: textTheme.bodyLarge),
      lines: [
        [
          if (showDate) _dayOf(entry.date, entries.dateFormat),
          ?merchantName,
          accountName,
          categoryName,
        ].join(' · '),
      ],
      status: status,
      badge: badge,
      elapsed: elapsed,
      amount: amount,
      amountColor: amountColor(
        context,
        entry.isIncome ? AmountKind.income : AmountKind.expense,
      ),
    );

    // Entries that are only shown cannot be deleted, so they cannot be swiped.
    if (!swipe || !entry.canEdit) return tile;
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
    this.swipe = true,
    required this.transfer,
    required this.onDeleted,
    this.showDate = false,
  });

  final Transfer transfer;
  final bool showDate;
  final bool swipe;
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
    EntryBadge? badge;
    ({DateTime since, DateTime Function() now, String Function(Duration) text})?
    elapsed;
    if (transfer.needsAttention) {
      badge = EntryBadge.attention;
      status = Text(
        l10n.historyAttentionTag,
        style: textTheme.bodySmall?.copyWith(
          color: scheme.error,
          fontWeight: FontWeight.w600,
        ),
      );
    } else if (transfer.isWaiting) {
      badge = EntryBadge.waiting;
      elapsed = (
        since: transfer.unsyncedSince,
        now: entries.now,
        text: (d) => l10n.historyWaitingTag(durationText(l10n, d)),
      );
    } else if (!transfer.complete) {
      status = Text(l10n.entryTransferOneHalfTitle, style: textTheme.bodySmall);
    }

    // Money only moves between two of your accounts: blue, neither white
    // (expense) nor green (income).
    final blue = amountColor(context, AmountKind.transfer);
    final tile = EntryRow(
      onTap: () => openEntry(context, transfer.focus),
      avatar: TransferAvatar(color: blue),
      title: Semantics(
        label: l10n.entryTransferSemantics(from, to),
        excludeSemantics: true,
        child: Text(title, style: textTheme.bodyLarge),
      ),
      lines: [if (showDate) _dayOf(transfer.date, entries.dateFormat), ?note],
      status: status,
      badge: badge,
      elapsed: elapsed,
      amount: amount,
      amountColor: blue,
      amountShare: 0.4,
    );

    // A split or web transfer is never part of a transfer made here, but a
    // half may be held read-only for another reason: then it is only shown.
    if (!swipe || transfer.halves.any((h) => h.isReadOnly)) return tile;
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

/// One line of the history, with its date, for the home screen's recent
/// entries (issue #88). The same row as in the history; a tap opens the entry,
/// but there is no swipe to delete on the home screen.
class RecentEntryTile extends StatelessWidget {
  const RecentEntryTile({super.key, required this.item});

  final ListItem item;

  @override
  Widget build(BuildContext context) {
    final transfer = item.transfer;
    return transfer != null
        ? _TransferTile(
            transfer: transfer,
            onDeleted: (_) {},
            showDate: true,
            swipe: false,
          )
        : _EntryTile(
            entry: item.entry!,
            onDeleted: (_) {},
            showDate: true,
            swipe: false,
          );
  }
}

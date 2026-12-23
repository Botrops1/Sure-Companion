import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:provider/provider.dart';

import '../domain/category.dart';
import '../domain/date_period.dart';
import '../domain/entry.dart' show isoDate;
import '../domain/money.dart';
import '../domain/month_stats.dart';
import '../l10n/app_localizations.dart';
import '../state/accounts_controller.dart';
import '../state/entries_controller.dart';
import '../state/sync_controller.dart' show OlderResult;
import 'panes.dart';
import 'widgets/category_avatar.dart';
import 'widgets/entry_row.dart';
import 'widgets/page_padding.dart';
import 'widgets/stats_rings.dart';

/// The stats of [month] from the phone's own copy (issue #106): for the
/// accounts on the home screen, or with [allAccounts] for every account added
/// to the app (the ones the phone downloads). Rebuilt whenever entries,
/// accounts or categories change.
MonthStats watchMonthStats(
  BuildContext context,
  DatePeriod month, {
  bool allAccounts = false,
}) {
  final entries = context.watch<EntriesController>();
  final accounts = context.watch<AccountsController>();
  return computeMonthStats(
    entries: entries.history,
    month: month,
    today: isoDate(entries.now()),
    accountIds: {
      for (final a in allAccounts ? accounts.added : accounts.onHome) a.id,
    },
    currency: accounts.familyCurrency,
    categoryOf: entries.categoryById,
  );
}

/// "December 2026".
String monthTitle(BuildContext context, DatePeriod month) {
  final date = parseIsoDate(month.start) ?? DateTime.now();
  return DateFormat.yMMMM(AppLocalizations.of(context).localeName).format(date);
}

/// The small card on the home screen, above the shortcuts (issue #106): this
/// month's expenses and income. A tap opens [StatsScreen].
class StatsCard extends StatelessWidget {
  const StatsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accounts = context.watch<AccountsController>();
    final entries = context.watch<EntriesController>();
    if (!accounts.loaded || accounts.onHome.isEmpty) {
      return const SizedBox.shrink();
    }
    final month = calendarMonth(entries.now());
    final stats = watchMonthStats(context, month);
    String amount(int cents) =>
        accounts.money.format(Money(cents, stats.currency));

    Widget figure(String label, int cents, Key key) => Expanded(
      child: Column(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: textTheme.labelMedium),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              amount(cents),
              maxLines: 1,
              style: textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        margin: EdgeInsets.zero,
        child: MergeSemantics(
          child: Semantics(
            button: true,
            hint: l10n.statsCardHint,
            child: InkWell(
              key: const Key('stats-card'),
              borderRadius: BorderRadius.circular(12),
              onTap: () => openPane<void>(context, const StatsScreen()),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            monthTitle(context, month),
                            // Like a section heading (Sure's grey, #101).
                            style: textTheme.titleSmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              figure(
                                l10n.statsExpenses,
                                stats.expenseCents,
                                const Key('stats-card-expenses'),
                              ),
                              const SizedBox(width: 12),
                              figure(
                                l10n.statsIncome,
                                stats.incomeCents,
                                const Key('stats-card-income'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The monthly stats (issue #106, decision Q38): the month with arrows (a
/// swipe also changes it), the two rings, the difference and the categories
/// of the outer ring. Works offline from the phone's copy; a month the phone
/// does not have yet is downloaded when the server can be reached.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key, this.initialMonth});

  /// The month to show first; this month when null.
  final DatePeriod? initialMonth;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  late DatePeriod _month;
  StatsSide _active = StatsSide.expense;

  /// One key per category row, so a tap on a slice can scroll to it.
  final Map<String, GlobalKey> _rowKeys = {};

  /// The row that blinks, and a counter that starts each blink anew.
  String? _blinkKey;
  int _blinkCount = 0;

  bool _downloading = false;
  OlderResult? _downloadResult;

  /// Months whose download was already tried by itself on arrival.
  final Set<String> _autoTried = {};

  /// The category list, the only part of the screen that scrolls.
  final ScrollController _list = ScrollController();

  @override
  void dispose() {
    _list.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _month =
        widget.initialMonth ??
        calendarMonth(context.read<EntriesController>().now());
  }

  DatePeriod get _current =>
      calendarMonth(context.read<EntriesController>().now());

  static int _index(DatePeriod month) {
    final d = parseIsoDate(month.start)!;
    return d.year * 12 + d.month;
  }

  /// The phone has [month] (issue #70: it keeps every month it downloaded).
  bool _kept(EntriesController entries, DatePeriod month) =>
      entries.historyPeriod.start.compareTo(month.start) <= 0;

  bool _canGoBack(EntriesController entries) =>
      _kept(entries, _month) &&
      _index(_current) - _index(_month) < EntriesController.maxOlderMonths;

  bool get _canGoForward => _month.start.compareTo(_current.start) < 0;

  void _go(int step) {
    final entries = context.read<EntriesController>();
    if (step < 0 && !_canGoBack(entries)) return;
    if (step > 0 && !_canGoForward) return;
    final d = parseIsoDate(_month.start)!;
    _toTop();
    setState(() {
      _month = calendarMonth(DateTime(d.year, d.month + step, 1));
      _downloadResult = null;
      _blinkKey = null;
    });
  }

  /// Downloads [_month] when it is the month right before the oldest one the
  /// phone keeps ("Load older" of the history, issue #19).
  Future<void> _download() async {
    final entries = context.read<EntriesController>();
    if (_downloading) return;
    if (calendarMonthBefore(entries.historyPeriod.start).start !=
        _month.start) {
      return;
    }
    setState(() {
      _downloading = true;
      _downloadResult = null;
    });
    final result = await entries.loadOlder();
    if (!mounted) return;
    setState(() {
      _downloading = false;
      _downloadResult = result;
    });
  }

  void _onSlice(StatsSlice slice) {
    setState(() {
      _blinkKey = slice.key;
      _blinkCount++;
    });
    final target = _rowKeys[slice.key]?.currentContext;
    if (target != null) {
      // Scrolls the row to the top as far as the list allows: a row near
      // the end stays where it can be, without empty space under the list;
      // the blink shows which one it is.
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final entries = context.watch<EntriesController>();
    final accounts = context.watch<AccountsController>();
    final kept = _kept(entries, _month);
    if (!kept &&
        !_downloading &&
        _autoTried.add(_month.start) &&
        calendarMonthBefore(entries.historyPeriod.start).start ==
            _month.start) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _download();
      });
    }

    final header = _MonthHeader(
      title: monthTitle(context, _month),
      onPrevious: _canGoBack(entries) ? () => _go(-1) : null,
      onNext: _canGoForward ? () => _go(1) : null,
    );

    final Widget body;
    // The toggle in the header; stored, so the screen opens the way the user
    // left it.
    final allAccounts = accounts.statsAllAccounts;
    final counted = allAccounts ? accounts.added : accounts.onHome;
    if (accounts.loaded && counted.isEmpty) {
      body = _scrolling(
        _Message(
          text: allAccounts ? l10n.statsNoAccountsAdded : l10n.statsNoAccounts,
        ),
      );
    } else if (!kept) {
      body = _scrolling(
        _NotDownloaded(
          downloading: _downloading,
          result: _downloadResult,
          onDownload: _download,
        ),
      );
    } else {
      body = _StatsBody(
        stats: watchMonthStats(context, _month, allAccounts: allAccounts),
        active: _active,
        rowKeys: _rowKeys,
        blinkKey: _blinkKey,
        blinkCount: _blinkCount,
        listController: _list,
        onSwitch: () {
          _toTop();
          setState(() {
            _active = _active == StatsSide.expense
                ? StatsSide.income
                : StatsSide.expense;
            _blinkKey = null;
          });
        },
        onSlice: _onSlice,
      ).build(context);
    }

    return Scaffold(
      appBar: AppBar(
        // Shrinks a little instead of ending in "…" with large text.
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(l10n.statsTitle)),
        actions: [
          // Which accounts count: the ones on the home screen, or all added
          // to the app (owner's request after the first phone test).
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: SegmentedButton<bool>(
              key: const Key('stats-scope'),
              showSelectedIcon: false,
              // Narrow, but each half keeps a 48 dp tap target.
              style: const ButtonStyle(
                padding: WidgetStatePropertyAll(
                  EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(l10n.statsScopeHome),
                  tooltip: l10n.statsScopeHomeTooltip,
                ),
                ButtonSegment(
                  value: true,
                  label: Text(l10n.statsScopeAll),
                  tooltip: l10n.statsScopeAllTooltip,
                ),
              ],
              selected: {allAccounts},
              onSelectionChanged: (choice) {
                _toTop();
                setState(() => _blinkKey = null);
                accounts.setStatsAllAccounts(choice.first);
              },
            ),
          ),
        ],
      ),
      body: GestureDetector(
        // A swipe to the right shows the month before, to the left the one
        // after.
        onHorizontalDragEnd: (details) {
          final v = details.primaryVelocity ?? 0;
          if (v > 300) _go(-1);
          if (v < -300) _go(1);
        },
        // The month and the rings stay where they are; only the list under
        // them scrolls (owner's request after the first phone test).
        child: Column(
          children: [
            header,
            Expanded(child: body),
          ],
        ),
      ),
    );
  }

  /// A message that scrolls when the text is large.
  Widget _scrolling(Widget child) => SingleChildScrollView(
    key: const Key('stats-list'),
    controller: _list,
    child: child,
  );

  /// The list starts at its top for another month or the other ring.
  void _toTop() {
    if (_list.hasClients) _list.jumpTo(0);
  }
}

class _MonthHeader extends StatelessWidget {
  const _MonthHeader({
    required this.title,
    required this.onPrevious,
    required this.onNext,
  });

  final String title;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      child: Row(
        children: [
          IconButton(
            key: const Key('stats-previous'),
            tooltip: l10n.statsPreviousMonth,
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left),
          ),
          Expanded(
            child: Semantics(
              header: true,
              liveRegion: true,
              // One line, shrunk if it must: the rings below need the room.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  title,
                  key: const Key('stats-month'),
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
          ),
          IconButton(
            key: const Key('stats-next'),
            tooltip: l10n.statsNextMonth,
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.bodyLarge,
    ),
  );
}

class _NotDownloaded extends StatelessWidget {
  const _NotDownloaded({
    required this.downloading,
    required this.result,
    required this.onDownload,
  });

  final bool downloading;
  final OlderResult? result;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final problem = switch (result) {
      OlderResult.offline => l10n.statsDownloadOffline,
      OlderResult.problem ||
      OlderResult.noAccounts => l10n.statsDownloadProblem,
      _ => null,
    };
    return Padding(
      key: const Key('stats-not-downloaded'),
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text(l10n.statsNotDownloaded, style: textTheme.titleMedium),
          const SizedBox(height: 8),
          Text(
            l10n.statsNotDownloadedBody,
            textAlign: TextAlign.center,
            style: textTheme.bodyMedium,
          ),
          if (problem != null) ...[
            const SizedBox(height: 8),
            Text(
              problem,
              textAlign: TextAlign.center,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          const SizedBox(height: 16),
          if (downloading)
            Column(
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 8),
                Text(l10n.statsDownloading),
              ],
            )
          else
            FilledButton(
              key: const Key('stats-download'),
              onPressed: onDownload,
              child: Text(l10n.statsDownload),
            ),
        ],
      ),
    );
  }
}

/// The rings, the difference and the note about other currencies, which stay
/// in place, and under them the category list, which scrolls.
class _StatsBody {
  const _StatsBody({
    required this.stats,
    required this.active,
    required this.rowKeys,
    required this.blinkKey,
    required this.blinkCount,
    required this.listController,
    required this.onSwitch,
    required this.onSlice,
  });

  final ScrollController listController;

  final MonthStats stats;
  final StatsSide active;
  final Map<String, GlobalKey> rowKeys;
  final String? blinkKey;
  final int blinkCount;
  final VoidCallback onSwitch;
  final ValueChanged<StatsSlice> onSlice;

  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final accounts = context.watch<AccountsController>();
    final entries = context.watch<EntriesController>();
    String amount(int cents) =>
        accounts.money.format(Money(cents, stats.currency));

    EntryCategory? categoryOf(StatsSlice s) =>
        entries.categoryById(s.categoryId);
    Color colorOf(StatsSlice s) {
      // Greys that stay visible on the page (the outline colours are only
      // hairlines).
      if (s.categoryId == null) {
        return scheme.onSurfaceVariant.withValues(alpha: 0.6);
      }
      final category = categoryOf(s);
      if (category == null) {
        return scheme.onSurfaceVariant.withValues(alpha: 0.35);
      }
      return parseHexColor(category.color) ?? scheme.onSurfaceVariant;
    }

    String nameOf(StatsSlice s) {
      if (s.categoryId == null) return l10n.categoryUncategorized;
      return categoryOf(s)?.name ?? l10n.waitingUnknownCategory;
    }

    final slices = stats.slicesOf(active);
    final total = stats.totalOf(active);
    final difference = stats.differenceCents;

    Widget rings(double size) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: StatsRings(
        stats: stats,
        active: active,
        colorOf: colorOf,
        expensesLabel: l10n.statsExpenses,
        incomeLabel: l10n.statsIncome,
        expensesAmount: amount(stats.expenseCents),
        incomeAmount: amount(stats.incomeCents),
        switchHint: active == StatsSide.expense
            ? l10n.statsShowIncomeHint
            : l10n.statsShowExpensesHint,
        onSwitch: onSwitch,
        onSlice: onSlice,
        maxSize: size,
      ),
    );

    final differenceRow = Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: MergeSemantics(
        child: LayoutBuilder(
          builder: (context, constraints) => Row(
            key: const Key('stats-difference'),
            children: [
              // One line: at the largest text size a long word would
              // otherwise break letter by letter beside a wide amount.
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    l10n.statsDifference,
                    maxLines: 1,
                    style: textTheme.bodyLarge,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _FittedAmount(
                text: '${difference > 0 ? '+' : ''}${amount(difference)}',
                maxWidth: constraints.maxWidth * 0.65,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final list = SingleChildScrollView(
      key: const Key('stats-list'),
      controller: listController,
      padding: pagePadding(context, const EdgeInsets.only(bottom: 16)),
      // Built all at once, not lazily: a tap on a slice must find the row of
      // a category far down the list to scroll to it. The list holds one row
      // per top-level category, so it is short.
      child: slices.isEmpty
          ? _Message(
              text: active == StatsSide.expense
                  ? l10n.statsNoExpenses
                  : l10n.statsNoIncome,
            )
          : Column(
              children: [
                for (final s in slices)
                  _CategoryRow(
                    key: rowKeys.putIfAbsent(s.key, GlobalKey.new),
                    rowKey: s.key,
                    name: nameOf(s),
                    category: categoryOf(s),
                    amount: amount(s.cents),
                    percent: l10n.statsPercent(_percent(s.cents, total)),
                    blink: blinkKey == s.key ? blinkCount : null,
                  ),
              ],
            ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // The rings take at most 280 dp and at most 45% of the height, so
        // the list keeps room on a short screen (landscape, large text).
        final size = math.max(
          120.0,
          math.min(280.0, constraints.maxHeight * 0.45),
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            rings(size),
            differenceRow,
            if (stats.otherCurrencyCount > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  l10n.statsOtherCurrencies(stats.otherCurrencyCount),
                  key: const Key('stats-other-currencies'),
                  style: textTheme.bodySmall,
                ),
              ),
            const SizedBox(height: 8),
            const Divider(height: 1),
            Expanded(child: list),
          ],
        );
      },
    );
  }

  /// A whole percent; "<1" for a slice that is there but rounds to 0.
  static String _percent(int cents, int total) {
    if (total <= 0) return '0';
    final value = cents * 100 / total;
    if (value > 0 && value < 1) return '<1';
    return math.min(100, value.round()).toString();
  }
}

/// One category of the outer ring: its tile, name, share and amount. When
/// [blink] changes to a number, the row blinks twice (issue #106: shows which
/// row a tap on a slice meant, also when the list cannot scroll it to the
/// top).
class _CategoryRow extends StatefulWidget {
  const _CategoryRow({
    super.key,
    required this.rowKey,
    required this.name,
    required this.category,
    required this.amount,
    required this.percent,
    required this.blink,
  });

  final String rowKey;
  final String name;
  final EntryCategory? category;
  final String amount;
  final String percent;
  final int? blink;

  @override
  State<_CategoryRow> createState() => _CategoryRowState();
}

class _CategoryRowState extends State<_CategoryRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void initState() {
    super.initState();
    if (widget.blink != null) _blink.forward(from: 0);
  }

  @override
  void didUpdateWidget(_CategoryRow old) {
    super.didUpdateWidget(old);
    if (widget.blink != null && widget.blink != old.blink) {
      _blink.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final category = widget.category;
    return AnimatedBuilder(
      animation: _blink,
      builder: (context, child) {
        // Two soft pulses, then back to normal.
        final t = _blink.isAnimating ? _blink.value : 0.0;
        final strength = math.sin(t * 2 * math.pi).abs();
        return DecoratedBox(
          key: Key('stats-row-${widget.rowKey}'),
          decoration: BoxDecoration(
            color: scheme.primary.withValues(alpha: 0.28 * strength),
          ),
          child: child,
        );
      },
      child: MergeSemantics(
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                if (category != null)
                  CategoryAvatar(category, size: 36)
                else
                  // The same grey icon as such an entry has in the lists.
                  const PlainEntryAvatar(),
                const SizedBox(width: 12),
                Expanded(child: Text(widget.name, style: textTheme.bodyLarge)),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _FittedAmount(
                      text: widget.amount,
                      maxWidth: MediaQuery.sizeOf(context).width * 0.45,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(widget.percent, style: textTheme.bodySmall),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// An amount that keeps its size as long as it fits in [maxWidth]; only an
/// extreme amount at the largest text size shrinks, so it never overflows.
class _FittedAmount extends StatelessWidget {
  const _FittedAmount({
    required this.text,
    required this.maxWidth,
    required this.style,
  });

  final String text;
  final double maxWidth;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: maxWidth),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerRight,
      child: Text(text, maxLines: 1, style: style),
    ),
  );
}

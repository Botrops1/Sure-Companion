import 'package:flutter/material.dart';

import '../domain/amount_input.dart';
import '../domain/date_period.dart';
import '../domain/entry.dart' show isoDate;
import '../domain/history_filter.dart';
import '../domain/money.dart';
import '../domain/sure_date_format.dart';
import '../l10n/app_localizations.dart';
import 'widgets/section_heading.dart';
import 'widgets/bottom_actions.dart';

/// What the filter screen lets the user choose from.
class HistoryFilterOptions {
  const HistoryFilterOptions({
    required this.accounts,
    required this.categories,
    required this.merchants,
    required this.tags,
    required this.currency,
    required this.money,
    required this.dateFormat,
  });

  final List<HistoryChoice> accounts;
  final List<HistoryChoice> categories;
  final List<HistoryChoice> merchants;
  final List<HistoryChoice> tags;

  /// The currency the amount fields are read in.
  final String currency;
  final MoneyFormat money;

  /// The family's date format (Sure's `strftime` spelling).
  final String dateFormat;
}

/// The filters of the transaction history (issue #50): accounts, categories,
/// merchants and tags with several choices each, the type, the period and the
/// amount. Opens with what is chosen now and gives back the new choice when the
/// user taps "Show entries" (or `null` when they leave without).
class HistoryFilterScreen extends StatefulWidget {
  const HistoryFilterScreen({
    super.key,
    required this.initial,
    required this.options,
  });

  final HistoryFilter initial;
  final HistoryFilterOptions options;

  @override
  State<HistoryFilterScreen> createState() => _HistoryFilterScreenState();
}

class _HistoryFilterScreenState extends State<HistoryFilterScreen> {
  late Set<String> _accounts;
  late Set<String> _categories;
  late Set<String> _merchants;
  late Set<String> _tags;
  HistoryKind? _kind;
  late DatePreset _dates;
  String? _from;
  String? _to;
  final _min = TextEditingController();
  final _max = TextEditingController();
  bool _minBad = false;
  bool _maxBad = false;
  bool _rangeBad = false;

  HistoryFilterOptions get _options => widget.options;

  @override
  void initState() {
    super.initState();
    _load(widget.initial);
  }

  void _load(HistoryFilter f) {
    _accounts = {...f.accountIds};
    _categories = {...f.categoryIds};
    _merchants = {...f.merchantIds};
    _tags = {...f.tagIds};
    _kind = f.kind;
    _dates = f.dates;
    _from = f.customStart;
    _to = f.customEnd;
    _min.text = f.minCents == null
        ? ''
        : _options.money.editable(Money(f.minCents!, _options.currency));
    _max.text = f.maxCents == null
        ? ''
        : _options.money.editable(Money(f.maxCents!, _options.currency));
    _minBad = _maxBad = _rangeBad = false;
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  /// An empty field, or 0, means "no limit". Returns false for something that
  /// is not an amount.
  (bool ok, int? cents) _read(String text) {
    if (text.trim().isEmpty) return (true, null);
    final parsed = parseAmount(text, _options.currency);
    if (parsed.cents != null) return (true, parsed.cents);
    if (parsed.problem == AmountProblem.zero) return (true, null);
    return (false, null);
  }

  void _show() {
    final min = _read(_min.text);
    final max = _read(_max.text);
    final range = min.$2 != null && max.$2 != null && min.$2! > max.$2!;
    if (!min.$1 || !max.$1 || range) {
      setState(() {
        _minBad = !min.$1;
        _maxBad = !max.$1;
        _rangeBad = range;
      });
      return;
    }
    Navigator.of(context).pop(
      widget.initial.copyWith(
        accountIds: _accounts,
        categoryIds: _categories,
        merchantIds: _merchants,
        tagIds: _tags,
        kind: _kind,
        dates: _dates,
        customStart: _from,
        customEnd: _to,
        minCents: min.$2,
        maxCents: max.$2,
      ),
    );
  }

  Future<void> _pickDate({required bool from}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate:
          parseIsoDate((from ? _from : _to) ?? '') ??
          parseIsoDate(_from ?? _to ?? '') ??
          DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) return;
    setState(() => from ? _from = isoDate(picked) : _to = isoDate(picked));
  }

  String _dateText(String? iso, String notSet) {
    final date = iso == null ? null : parseIsoDate(iso);
    return date == null ? notSet : formatSureDate(date, _options.dateFormat);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;

    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: SectionHeading(text),
    );

    Widget chips<T>(
      List<(T, String)> choices,
      T selected,
      void Function(T) onSelected,
    ) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(
          spacing: 8,
          children: [
            for (final (value, label) in choices)
              ChoiceChip(
                label: Text(label),
                selected: selected == value,
                onSelected: (_) => setState(() => onSelected(value)),
              ),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.historyFilterTitle),
        actions: [
          TextButton(
            key: const ValueKey('history-filter-reset'),
            onPressed: () => setState(() => _load(HistoryFilter.none)),
            child: Text(l10n.historyFilterReset),
          ),
        ],
      ),
      // The same pinned bar as the other forms (issue #87, U8); in the body,
      // so it stays above the keyboard while an amount is typed.
      body: WithBottomActions(
        actions: BottomActions(
          primary: FilledButton(
            key: const ValueKey('history-filter-show'),
            onPressed: _show,
            child: Text(l10n.historyFilterShow),
          ),
        ),
        content: ListView(
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              // Room above and below, so the note does not touch the app bar
              // or the first group (issue #86, U25).
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(l10n.historyFilterNote, style: textTheme.bodySmall),
            ),
            _MultiSelect(
              keyName: 'accounts',
              title: l10n.historyFilterAccounts,
              choices: _options.accounts,
              selected: _accounts,
              onChanged: (s) => setState(() => _accounts = s),
            ),
            _MultiSelect(
              keyName: 'categories',
              title: l10n.historyFilterCategories,
              choices: _options.categories,
              selected: _categories,
              onChanged: (s) => setState(() => _categories = s),
            ),
            _MultiSelect(
              keyName: 'merchants',
              title: l10n.historyFilterMerchants,
              choices: _options.merchants,
              selected: _merchants,
              onChanged: (s) => setState(() => _merchants = s),
            ),
            _MultiSelect(
              keyName: 'tags',
              title: l10n.historyFilterTags,
              choices: _options.tags,
              selected: _tags,
              onChanged: (s) => setState(() => _tags = s),
            ),
            heading(l10n.historyFilterType),
            chips<HistoryKind?>(
              [
                (null, l10n.historyFilterTypeAll),
                (HistoryKind.expense, l10n.historyFilterTypeExpense),
                (HistoryKind.income, l10n.historyFilterTypeIncome),
                (HistoryKind.transfer, l10n.historyFilterTypeTransfer),
              ],
              _kind,
              (v) => _kind = v,
            ),
            heading(l10n.historyFilterPeriod),
            chips<DatePreset>(
              [
                (DatePreset.any, l10n.historyPeriodAny),
                (DatePreset.last7, l10n.historyPeriodLast7),
                (DatePreset.last30, l10n.historyPeriodLast30),
                (DatePreset.thisPeriod, l10n.historyPeriodThis),
                (DatePreset.lastPeriod, l10n.historyPeriodLast),
                (DatePreset.custom, l10n.historyPeriodCustom),
              ],
              _dates,
              (v) => _dates = v,
            ),
            if (_dates == DatePreset.custom) ...[
              _DateRow(
                keyName: 'from',
                label: l10n.historyPeriodFrom,
                value: _dateText(_from, l10n.historyPeriodNotSet),
                hasValue: _from != null,
                clearLabel: l10n.historyPeriodClearDate,
                onTap: () => _pickDate(from: true),
                onClear: () => setState(() => _from = null),
              ),
              _DateRow(
                keyName: 'to',
                label: l10n.historyPeriodTo,
                value: _dateText(_to, l10n.historyPeriodNotSet),
                hasValue: _to != null,
                clearLabel: l10n.historyPeriodClearDate,
                onTap: () => _pickDate(from: false),
                onClear: () => setState(() => _to = null),
              ),
            ],
            heading(l10n.historyFilterAmount),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              // One under the other: side by side they would be too narrow at
              // large text sizes.
              child: Column(
                children: [
                  TextField(
                    key: const ValueKey('history-filter-min'),
                    controller: _min,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.historyFilterAmountMin,
                      suffixText: _options.money.symbolFor(_options.currency),
                      errorText: _minBad
                          ? l10n.historyFilterAmountProblem
                          : null,
                    ),
                    onChanged: (_) => setState(() {
                      _minBad = false;
                      _rangeBad = false;
                    }),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    key: const ValueKey('history-filter-max'),
                    controller: _max,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: l10n.historyFilterAmountMax,
                      suffixText: _options.money.symbolFor(_options.currency),
                      errorText: _maxBad
                          ? l10n.historyFilterAmountProblem
                          : _rangeBad
                          ? l10n.historyFilterAmountRange
                          : null,
                    ),
                    onChanged: (_) => setState(() {
                      _maxBad = false;
                      _rangeBad = false;
                    }),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A closed list that opens to a checkbox per choice ("drop-down list with
/// multi-select"). The line says how many are chosen.
class _MultiSelect extends StatelessWidget {
  const _MultiSelect({
    required this.keyName,
    required this.title,
    required this.choices,
    required this.selected,
    required this.onChanged,
  });

  final String keyName;
  final String title;
  final List<HistoryChoice> choices;
  final Set<String> selected;
  final void Function(Set<String>) onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ExpansionTile(
      key: ValueKey('history-filter-$keyName'),
      title: Text(title),
      subtitle: selected.isEmpty
          ? null
          : Text(l10n.historyFilterSelected(selected.length)),
      shape: const Border(),
      collapsedShape: const Border(),
      children: [
        if (choices.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(l10n.historyFilterNothingToChoose),
            ),
          ),
        for (final choice in choices)
          CheckboxListTile(
            value: selected.contains(choice.id),
            title: Text(choice.label),
            controlAffinity: ListTileControlAffinity.leading,
            onChanged: (on) => onChanged({
              for (final id in selected)
                if (id != choice.id) id,
              if (on ?? false) choice.id,
            }),
          ),
      ],
    );
  }
}

class _DateRow extends StatelessWidget {
  const _DateRow({
    required this.keyName,
    required this.label,
    required this.value,
    required this.hasValue,
    required this.clearLabel,
    required this.onTap,
    required this.onClear,
  });

  final String keyName;
  final String label;
  final String value;
  final bool hasValue;
  final String clearLabel;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: ValueKey('history-filter-date-$keyName'),
      title: Text(label),
      subtitle: Text(value),
      leading: const Icon(Icons.event_outlined),
      trailing: hasValue
          ? IconButton(
              tooltip: clearLabel,
              icon: const Icon(Icons.close),
              onPressed: onClear,
            )
          : null,
      onTap: onTap,
    );
  }
}

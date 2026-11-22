import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/category.dart';
import '../../l10n/app_localizations.dart';
import '../split_editor.dart';
import 'category_avatar.dart';

/// The rows of a split entry (the owner's design): the first row has a "+"
/// button, an amount field and a category drop-down; every other row has an "X"
/// button instead of the "+". Under the rows, one line says how much is still
/// to be assigned.
class SplitRows extends StatelessWidget {
  const SplitRows({
    super.key,
    required this.editor,
    required this.categories,
    required this.currencySymbol,
    required this.enabled,
    required this.showErrors,
    required this.onPickCategory,
    required this.onRemove,
    required this.formatMoney,
  });

  final SplitEditor editor;
  final List<EntryCategory> categories;
  final String currencySymbol;
  final bool enabled;

  /// The user tried to save: show what is missing in red.
  final bool showErrors;
  final void Function(int index) onPickCategory;
  final void Function(int index) onRemove;

  /// An amount as shown in a sentence (`12,50 €`).
  final String Function(int cents) formatMoney;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final balance = editor.balance();
    final problem = showErrors ? editor.problem() : null;

    final left = balance.left;
    String? info;
    var isError = false;
    if (balance.totalCents == null) {
      info = l10n.entrySplitNeedTotal;
    } else if (!balance.complete) {
      info = left == null ? null : l10n.entrySplitLeft(formatMoney(left));
      // Over already, with an empty row still to fill: say it is too much.
      if (left != null && left < 0) {
        info = l10n.entrySplitOver(formatMoney(-left));
        isError = true;
      }
    } else if (left == 0) {
      info = l10n.entrySplitFits;
    } else if (left! > 0) {
      info = l10n.entrySplitLeft(formatMoney(left));
      isError = true;
    } else {
      info = l10n.entrySplitOver(formatMoney(-left));
      isError = true;
    }

    String? problemText;
    switch (problem) {
      case null:
        break;
      case SplitProblem.needTotal:
        problemText = l10n.entrySplitNeedTotal;
      case SplitProblem.needAmounts:
        problemText = l10n.entrySplitNeedAmounts;
      case SplitProblem.needCategories:
        problemText = l10n.entrySplitNeedCategories;
      case SplitProblem.sumMismatch:
        problemText = l10n.entrySplitSumError(
          formatMoney(balance.typedSum),
          formatMoney(balance.totalCents!),
        );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < editor.rows.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _row(context, l10n, scheme, textTheme, i),
          ),
        if (info != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 4),
            child: Text(
              info,
              key: const ValueKey('split-info'),
              style: textTheme.bodyMedium?.copyWith(
                color: isError ? scheme.error : scheme.onSurfaceVariant,
              ),
            ),
          ),
        if (problemText != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 4),
            child: Text(
              problemText,
              key: const ValueKey('split-error'),
              style: textTheme.bodyMedium?.copyWith(color: scheme.error),
            ),
          ),
      ],
    );
  }

  Widget _row(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme scheme,
    TextTheme textTheme,
    int i,
  ) {
    final row = editor.rows[i];
    final category = [
      for (final c in categories)
        if (c.id == row.categoryId) c,
    ].firstOrNull;
    final isFirst = i == 0;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        IconButton(
          key: ValueKey(isFirst ? 'split-add' : 'split-remove-$i'),
          icon: Icon(isFirst ? Icons.add : Icons.close),
          tooltip: isFirst ? l10n.entrySplitAdd : l10n.entrySplitRemove,
          onPressed: !enabled
              ? null
              : isFirst
              ? (editor.canAdd ? editor.add : null)
              : () => onRemove(i),
        ),
        const SizedBox(width: 4),
        SizedBox(
          width: 112,
          child: TextField(
            key: ValueKey('split-amount-$i'),
            controller: row.amount,
            enabled: enabled,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              LengthLimitingTextInputFormatter(20),
            ],
            decoration: InputDecoration(
              isDense: true,
              labelText: l10n.entrySplitAmountLabel(i + 1),
              suffixText: currencySymbol,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: InkWell(
            key: ValueKey('split-category-$i'),
            onTap: enabled ? () => onPickCategory(i) : null,
            child: InputDecorator(
              decoration: InputDecoration(
                isDense: true,
                labelText: l10n.entrySplitCategoryChoose,
                suffixIcon: const Icon(Icons.arrow_drop_down),
                errorText: showErrors && row.categoryId == null ? '' : null,
                errorStyle: const TextStyle(height: 0, fontSize: 0),
              ),
              child: Row(
                children: [
                  if (category != null) ...[
                    CategoryAvatar(category, size: 20),
                    const SizedBox(width: 8),
                  ],
                  Expanded(
                    child: Text(
                      category?.label ?? '',
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyLarge,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

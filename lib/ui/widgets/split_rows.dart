import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/category.dart';
import '../../l10n/app_localizations.dart';
import '../split_editor.dart';
import 'category_avatar.dart';

/// The rows of a split entry (the owner's design): the first row has a "+"
/// button, an amount field and a category (or account) field; every other row
/// has an "X" button instead of the "+". Under the rows, one line says how much
/// is still to be assigned. The split by category and the split by account
/// (issue #69) use the same rows; only [choiceField] differs.
class SplitRows extends StatelessWidget {
  const SplitRows({
    super.key,
    required this.editor,
    required this.choiceField,
    required this.needChoicesText,
    required this.currencySymbol,
    required this.enabled,
    required this.showErrors,
    required this.onRemove,
    required this.formatMoney,
    this.canAdd = true,
    this.markBadAmounts = false,
  });

  final SplitEditor editor;

  /// The field right of row [index]'s amount (category or account).
  final Widget Function(BuildContext context, int index) choiceField;

  /// What the red line says when a row has no category or account.
  final String needChoicesText;
  final String currencySymbol;
  final bool enabled;

  /// The user tried to save: show what is missing in red.
  final bool showErrors;

  /// The user tried to keep a draft: amounts that are not valid get a red line
  /// (empty ones are fine in a draft).
  final bool markBadAmounts;

  /// "+" may add a row (besides the editor's own limit).
  final bool canAdd;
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
      case SplitProblem.needChoices:
        problemText = needChoicesText;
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
    final isFirst = i == 0;
    final badAmount =
        (showErrors || markBadAmounts) &&
        row.amount.text.trim().isNotEmpty &&
        editor.balance().amounts[i] == null;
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
              ? (editor.canAdd && canAdd ? editor.add : null)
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
              errorText: badAmount ? '' : null,
              errorStyle: const TextStyle(height: 0, fontSize: 0),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(child: choiceField(context, i)),
      ],
    );
  }
}

/// The category field of a split row (split by category).
class SplitCategoryField extends StatelessWidget {
  const SplitCategoryField({
    super.key,
    required this.index,
    required this.categoryId,
    required this.categories,
    required this.enabled,
    required this.showErrors,
    required this.onPick,
  });

  final int index;
  final String? categoryId;
  final List<EntryCategory> categories;
  final bool enabled;
  final bool showErrors;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final category = [
      for (final c in categories)
        if (c.id == categoryId) c,
    ].firstOrNull;
    return InkWell(
      key: ValueKey('split-category-$index'),
      onTap: enabled ? onPick : null,
      child: InputDecorator(
        decoration: InputDecoration(
          isDense: true,
          labelText: l10n.entrySplitCategoryChoose,
          suffixIcon: const Icon(Icons.arrow_drop_down),
          errorText: showErrors && categoryId == null ? '' : null,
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
    );
  }
}

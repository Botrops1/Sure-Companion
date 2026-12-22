import 'package:flutter/material.dart';

import '../../domain/entry.dart';
import '../../l10n/app_localizations.dart';

/// The choice between expense, income and (with [withTransfer]) transfer, the
/// same on the transaction form, the shortcut editor and the mask editor.
///
/// With large text the check mark is left out and a word that still does not
/// fit shrinks a little: it used to break in the middle ("Expens-e").
class TypeTabs extends StatelessWidget {
  const TypeTabs({
    super.key,
    required this.selected,
    required this.onChanged,
    this.withTransfer = true,
  });

  final EntryType selected;

  /// Null while the form is saving.
  final ValueChanged<EntryType>? onChanged;
  final bool withTransfer;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onChanged = this.onChanged;
    ButtonSegment<EntryType> segment(EntryType type, String label) =>
        ButtonSegment(
          value: type,
          label: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(label, maxLines: 1),
          ),
        );
    return SegmentedButton<EntryType>(
      showSelectedIcon: MediaQuery.textScalerOf(context).scale(1) < 1.3,
      segments: [
        segment(EntryType.expense, l10n.entryTypeExpense),
        segment(EntryType.income, l10n.entryTypeIncome),
        if (withTransfer)
          segment(EntryType.transferOut, l10n.entryTypeTransfer),
      ],
      selected: {selected},
      onSelectionChanged: onChanged == null
          ? null
          : (value) => onChanged(value.first),
    );
  }
}

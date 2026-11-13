import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/entries_controller.dart';

/// A plain list of the family's categories (plan 13, screen 5; colours,
/// icons and ordering by use come in M6). Returns the id of the chosen one.
class CategoryPickerScreen extends StatelessWidget {
  const CategoryPickerScreen({super.key, this.selectedId});

  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categories = context.watch<EntriesController>().categories;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.categoryPickerTitle)),
      body: categories.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.entryNoCategoriesBody),
            )
          : ListView.builder(
              itemCount: categories.length,
              itemBuilder: (context, index) {
                final category = categories[index];
                final selected = category.id == selectedId;
                return ListTile(
                  title: Text(category.label),
                  selected: selected,
                  trailing: selected
                      ? Icon(
                          Icons.check,
                          semanticLabel: l10n.categoryPickerSelected,
                        )
                      : null,
                  onTap: () => Navigator.of(context).pop(category.id),
                );
              },
            ),
    );
  }
}

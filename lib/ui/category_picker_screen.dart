import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/category.dart';
import '../domain/category_order.dart';
import '../l10n/app_localizations.dart';
import '../state/entries_controller.dart';
import '../state/lookups_controller.dart';
import 'widgets/category_avatar.dart';

/// The family's categories (plan 13, screen 5): coloured icon tiles with their
/// subcategories under them, the most used first (or by name, the user's
/// choice, kept on the phone). Returns the id of the chosen one.
class CategoryPickerScreen extends StatelessWidget {
  const CategoryPickerScreen({super.key, this.selectedId});

  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final categories = context.watch<EntriesController>().categories;
    final lookups = context.watch<LookupsController>();
    final groups = lookups.categoryGroups(categories);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.categoryPickerTitle),
        actions: [
          PopupMenuButton<CategorySort>(
            tooltip: l10n.categoryPickerOrder,
            icon: const Icon(Icons.swap_vert),
            initialValue: lookups.categorySort,
            onSelected: lookups.setCategorySort,
            itemBuilder: (context) => [
              CheckedPopupMenuItem(
                value: CategorySort.use,
                checked: lookups.categorySort == CategorySort.use,
                child: Text(l10n.categorySortUse),
              ),
              CheckedPopupMenuItem(
                value: CategorySort.name,
                checked: lookups.categorySort == CategorySort.name,
                child: Text(l10n.categorySortName),
              ),
            ],
          ),
        ],
      ),
      body: categories.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.entryNoCategoriesBody),
            )
          : ListView(
              children: [
                for (final group in groups) ...[
                  _tile(context, group.category, indent: false),
                  for (final child in group.children)
                    _tile(context, child, indent: true),
                ],
              ],
            ),
    );
  }

  Widget _tile(
    BuildContext context,
    EntryCategory category, {
    required bool indent,
  }) {
    final l10n = AppLocalizations.of(context);
    final selected = category.id == selectedId;
    return ListTile(
      contentPadding: EdgeInsetsDirectional.only(
        start: indent ? 40 : 16,
        end: 16,
      ),
      leading: CategoryAvatar(category, size: indent ? 32 : 40),
      // The name alone: the tile sits under its parent.
      title: Text(category.name, semanticsLabel: category.label),
      selected: selected,
      trailing: selected
          ? Icon(Icons.check, semanticLabel: l10n.categoryPickerSelected)
          : null,
      onTap: () => Navigator.of(context).pop(category.id),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/shortcut.dart';
import '../l10n/app_localizations.dart';
import '../state/shortcuts_controller.dart';
import 'shortcut_checks.dart';
import 'shortcut_editor_screen.dart';
import 'widgets/bottom_actions.dart';

/// The user's shortcuts (plan 13, screen 11): create, change and drag into
/// order. A shortcut that points at something deleted on the server is marked.
class ShortcutsScreen extends StatelessWidget {
  const ShortcutsScreen({super.key});

  void _edit(BuildContext context, [String? id]) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => ShortcutEditorScreen(shortcutId: id),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final controller = context.watch<ShortcutsController>();
    final list = controller.shortcuts;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.shortcutsTitle)),
      body: SafeArea(
        child: WithBottomActions(
          // "New shortcut" is pinned at the bottom, full width (issue #87, U8).
          actions: BottomActions(
            primary: FilledButton.icon(
              icon: const Icon(Icons.add),
              label: Text(l10n.shortcutsAdd),
              onPressed: () => _edit(context),
            ),
          ),
          content: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(l10n.shortcutsIntro),
              const SizedBox(height: 16),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(l10n.shortcutsNone),
                )
              else
                ReorderableListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  buildDefaultDragHandles: false,
                  itemCount: list.length,
                  onReorderItem: controller.reorder,
                  itemBuilder: (context, index) => _ShortcutTile(
                    key: ValueKey(list[index].id),
                    shortcut: list[index],
                    index: index,
                    onTap: () => _edit(context, list[index].id),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShortcutTile extends StatelessWidget {
  const _ShortcutTile({
    super.key,
    required this.shortcut,
    required this.index,
    required this.onTap,
  });

  final Shortcut shortcut;
  final int index;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final problems = shortcutProblems(context, shortcut);
    final summary = shortcutSummary(context, shortcut, problems);
    final lines = shortcutProblemLines(l10n, problems);
    return Card(
      // A gap to the next card in the list (cards have no margin, U5).
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: shortcutIcon(context, shortcut, problems, size: 32),
        title: Text(shortcut.label),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (summary.isNotEmpty)
              Text(summary.join(' · '))
            else if (!problems.any)
              Text(l10n.shortcutSummaryNothing),
            for (final line in lines)
              Text(line, style: TextStyle(color: scheme.error)),
          ],
        ),
        trailing: ReorderableDragStartListener(
          index: index,
          child: Tooltip(
            message: l10n.shortcutsDragHandle,
            child: const SizedBox(
              width: 48,
              height: 48,
              child: Icon(Icons.drag_handle),
            ),
          ),
        ),
      ),
    );
  }
}

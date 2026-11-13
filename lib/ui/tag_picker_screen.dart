import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/lookups_controller.dart';
import 'widgets/category_avatar.dart';

/// The tag picker (plan 13, screen 6): every tag as a chip with its colour; tap
/// to switch on or off. Returns the chosen ids with "Done" (the back button
/// keeps what was there before).
///
/// [selected] may hold ids the phone does not list (a tag the server stopped
/// listing, or one made after the last download). They are kept as they are:
/// nothing is dropped silently.
class TagPickerScreen extends StatefulWidget {
  const TagPickerScreen({super.key, required this.selected});

  final Set<String> selected;

  @override
  State<TagPickerScreen> createState() => _TagPickerScreenState();
}

class _TagPickerScreenState extends State<TagPickerScreen> {
  late final Set<String> _chosen = {...widget.selected};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tags = context.watch<LookupsController>().tags;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.tagPickerTitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(_chosen),
            child: Text(l10n.tagPickerDone),
          ),
        ],
      ),
      body: tags.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.tagPickerEmpty),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in tags)
                      FilterChip(
                        avatar: ColorDot(parseHexColor(t.color)),
                        label: Text(t.name),
                        selected: _chosen.contains(t.id),
                        onSelected: (on) => setState(() {
                          if (on) {
                            _chosen.add(t.id);
                          } else {
                            _chosen.remove(t.id);
                          }
                        }),
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../domain/tag.dart';
import '../l10n/app_localizations.dart';
import '../state/lookups_controller.dart';
import 'widgets/category_avatar.dart';
import 'widgets/page_padding.dart';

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
  final _search = TextEditingController();
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _search.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _create(String name) async {
    setState(() => _creating = true);
    final tag = await context.read<LookupsController>().createTag(name);
    if (!mounted) return;
    setState(() {
      _creating = false;
      if (tag != null) _chosen.add(tag.id);
      _search.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tags = context.watch<LookupsController>().tags;
    final typed = _search.text.trim().toLowerCase();
    final shown = [
      for (final t in tags)
        if (typed.isEmpty || t.name.toLowerCase().contains(typed)) t,
    ];
    final clean = cleanTagName(_search.text);
    final canCreate = clean != null && tagNamed(tags, clean) == null;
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
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _search,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(50)],
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                labelText: l10n.tagPickerSearch,
              ),
            ),
          ),
          if (canCreate)
            ListTile(
              leading: const Icon(Icons.add),
              title: Text(l10n.tagPickerCreate(clean)),
              subtitle: Text(l10n.tagPickerCreateHint),
              enabled: !_creating,
              onTap: () => _create(clean),
            ),
          Expanded(
            child: ListView(
              padding: pagePadding(context, const EdgeInsets.all(16)),
              children: [
                if (tags.isEmpty && !canCreate)
                  Text(l10n.tagPickerEmpty)
                else if (shown.isEmpty && !canCreate)
                  Text(l10n.tagPickerNoMatch),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in shown)
                      FilterChip(
                        avatar: ColorDot(parseHexColor(t.color)),
                        label: Text(
                          t.isPending ? l10n.entryTagNewMark(t.name) : t.name,
                        ),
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
          ),
        ],
      ),
    );
  }
}

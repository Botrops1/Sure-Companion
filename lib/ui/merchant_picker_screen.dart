import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/merchant.dart';
import '../l10n/app_localizations.dart';
import '../state/lookups_controller.dart';

/// What the merchant picker hands back.
sealed class MerchantPick {
  const MerchantPick();
}

/// A merchant the server has.
class ExistingMerchant extends MerchantPick {
  const ExistingMerchant(this.id);
  final String id;
}

/// A name the user typed that the server does not have yet (decision Q7: the
/// sync makes it before the entry is sent).
class NewMerchant extends MerchantPick {
  const NewMerchant(this.name);
  final String name;
}

/// "No merchant".
class NoMerchant extends MerchantPick {
  const NoMerchant();
}

/// The merchant picker (plan 13, screen 6): a search box over the family's
/// merchants. What does not match can be added as a new merchant. Merchants have
/// no colour in Sure's API, so they are plain text.
class MerchantPickerScreen extends StatefulWidget {
  const MerchantPickerScreen({
    super.key,
    this.selectedId,
    this.newName,
    this.canClear = true,
  });

  final String? selectedId;

  /// A new merchant already chosen earlier on the form.
  final String? newName;

  /// False for an entry the server has: Sure ignores a blank merchant, so it
  /// can be replaced but not removed (plan 1).
  final bool canClear;

  @override
  State<MerchantPickerScreen> createState() => _MerchantPickerScreenState();
}

class _MerchantPickerScreenState extends State<MerchantPickerScreen> {
  final _search = TextEditingController();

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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lookups = context.watch<LookupsController>();
    final typed = _search.text.trim().toLowerCase();
    final merchants = [
      for (final m in lookups.merchants)
        if (typed.isEmpty || m.name.toLowerCase().contains(typed)) m,
    ];
    final clean = cleanMerchantName(_search.text);
    final canAdd =
        clean != null && merchantNamed(lookups.merchants, clean) == null;
    final selectedNew = widget.newName;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.merchantPickerTitle)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _search,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                labelText: l10n.merchantPickerSearch,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                if (canAdd)
                  ListTile(
                    leading: const Icon(Icons.add),
                    title: Text(l10n.merchantPickerNew(clean)),
                    subtitle: Text(l10n.merchantPickerNewHint),
                    onTap: () => Navigator.of(context).pop(NewMerchant(clean)),
                  ),
                if (widget.canClear &&
                    typed.isEmpty &&
                    (widget.selectedId != null || selectedNew != null))
                  ListTile(
                    leading: const Icon(Icons.block),
                    title: Text(l10n.merchantPickerNone),
                    onTap: () => Navigator.of(context).pop(const NoMerchant()),
                  ),
                if (!widget.canClear && typed.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text(
                      l10n.merchantPickerCannotClear,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                if (merchants.isEmpty && !canAdd)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(l10n.merchantPickerEmpty),
                  ),
                for (final m in merchants)
                  ListTile(
                    title: Text(m.name),
                    selected: m.id == widget.selectedId,
                    trailing: m.id == widget.selectedId
                        ? Icon(
                            Icons.check,
                            semanticLabel: l10n.categoryPickerSelected,
                          )
                        : null,
                    onTap: () =>
                        Navigator.of(context).pop(ExistingMerchant(m.id)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

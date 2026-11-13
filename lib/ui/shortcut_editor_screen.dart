import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../domain/account.dart';
import '../domain/entry.dart';
import '../domain/shortcut.dart';
import '../l10n/app_localizations.dart';
import '../security/safe_logger.dart';
import '../state/accounts_controller.dart';
import '../state/entries_controller.dart';
import '../state/lookups_controller.dart';
import '../state/shortcuts_controller.dart';
import 'category_picker_screen.dart';
import 'merchant_picker_screen.dart';
import 'shortcut_checks.dart';
import 'tag_picker_screen.dart';
import 'widgets/category_avatar.dart';

/// Makes a shortcut, or changes one ([shortcutId]). Everything except the name
/// is optional: a shortcut fills in what it holds. A part that points at
/// something deleted on the server is shown in red and has to be replaced or
/// removed before the shortcut can be saved (plan 14, M8).
class ShortcutEditorScreen extends StatefulWidget {
  const ShortcutEditorScreen({super.key, this.shortcutId});

  final String? shortcutId;

  @override
  State<ShortcutEditorScreen> createState() => _ShortcutEditorScreenState();
}

class _ShortcutEditorScreenState extends State<ShortcutEditorScreen> {
  final _label = TextEditingController();
  final _note = TextEditingController();

  EntryType _type = EntryType.expense;
  String? _accountId;
  String? _categoryId;
  String? _merchantId;
  String? _newMerchantName;
  List<String> _tagIds = [];
  bool _triedToSave = false;
  bool _saving = false;
  bool _saveFailed = false;

  /// The shortcut being changed, or null for a new one (or one that was
  /// deleted meanwhile, see [_gone]).
  Shortcut? _original;
  bool _gone = false;

  bool get _editing => widget.shortcutId != null;

  @override
  void initState() {
    super.initState();
    final id = widget.shortcutId;
    if (id != null) {
      final shortcut = context.read<ShortcutsController>().byId(id);
      if (shortcut == null) {
        _gone = true;
      } else {
        _original = shortcut;
        _label.text = shortcut.label;
        _note.text = shortcut.note ?? '';
        _type = shortcut.type;
        _accountId = shortcut.accountId;
        _categoryId = shortcut.categoryId;
        _merchantId = shortcut.merchantId;
        _newMerchantName = shortcut.newMerchantName;
        _tagIds = [...shortcut.tagIds];
      }
    }
    // Repaint the error text while the user corrects the name.
    _label.addListener(() {
      if (_triedToSave) setState(() {});
    });
  }

  @override
  void dispose() {
    _label.dispose();
    _note.dispose();
    super.dispose();
  }

  /// What the editor holds right now, as a shortcut: the problems are checked
  /// on this, so a replacement clears its warning at once.
  Shortcut _current() => Shortcut(
    id: widget.shortcutId ?? '',
    label: _label.text,
    position: _original?.position ?? 0,
    type: _type,
    accountId: _accountId,
    categoryId: _categoryId,
    merchantId: _merchantId,
    newMerchantName: _newMerchantName,
    note: _note.text,
    tagIds: _tagIds,
  );

  Future<void> _pickCategory(bool gone) async {
    final picked = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) =>
            CategoryPickerScreen(selectedId: gone ? null : _categoryId),
      ),
    );
    if (picked != null && mounted) setState(() => _categoryId = picked);
  }

  Future<void> _pickMerchant(bool gone) async {
    final picked = await Navigator.of(context).push<MerchantPick>(
      MaterialPageRoute(
        builder: (_) => MerchantPickerScreen(
          selectedId: gone ? null : _merchantId,
          newName: _newMerchantName,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      switch (picked) {
        case ExistingMerchant(:final id):
          _merchantId = id;
          _newMerchantName = null;
        case NewMerchant(:final name):
          _merchantId = null;
          _newMerchantName = name;
        case NoMerchant():
          _merchantId = null;
          _newMerchantName = null;
      }
    });
  }

  Future<void> _pickTags() async {
    final picked = await Navigator.of(context).push<Set<String>>(
      MaterialPageRoute(
        builder: (_) => TagPickerScreen(selected: {..._tagIds}),
      ),
    );
    if (picked != null && mounted) setState(() => _tagIds = [...picked]);
  }

  Future<void> _save(ShortcutProblems problems) async {
    setState(() {
      _triedToSave = true;
      _saveFailed = false;
    });
    final label = cleanShortcutLabel(_label.text);
    // A part that is gone has to be replaced or removed first.
    if (label == null || problems.any) return;
    final note = _note.text.trim();
    final draft = ShortcutDraft(
      label: label,
      type: _type,
      accountId: _accountId,
      categoryId: _categoryId,
      merchantId: _merchantId,
      newMerchantName: _newMerchantName,
      note: note.isEmpty ? null : note,
      tagIds: _tagIds,
    );
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final controller = context.read<ShortcutsController>();
    setState(() => _saving = true);
    try {
      final saved = _editing
          ? await controller.update(widget.shortcutId!, draft)
          : (await controller.create(draft)).isNotEmpty;
      navigator.pop();
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(saved ? l10n.shortcutSaved : l10n.shortcutGoneBody),
          ),
        );
    } catch (e) {
      SafeLogger.instance.log(LogEvent.uiError, error: e);
      if (mounted) {
        setState(() {
          _saving = false;
          _saveFailed = true;
        });
      }
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final controller = context.read<ShortcutsController>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.shortcutDeleteConfirmTitle),
        content: Text(l10n.shortcutDeleteConfirmBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.shortcutDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await controller.delete(widget.shortcutId!);
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.shortcutDeleted)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    if (_gone) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.shortcutEditTitle)),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(l10n.shortcutGoneBody),
        ),
      );
    }

    final accounts = context.watch<AccountsController>();
    final entries = context.watch<EntriesController>();
    final lookups = context.watch<LookupsController>();
    final problems = shortcutProblems(context, _current());
    final usable = [
      for (final a in accounts.shown)
        if (!a.isGone) a,
    ];
    final category = [
      for (final c in entries.categories)
        if (c.id == _categoryId) c,
    ].firstOrNull;
    final labelEmpty = cleanShortcutLabel(_label.text) == null;
    final replace = l10n.shortcutReplaceRequired;
    final goneStyle = textTheme.bodyLarge?.copyWith(color: scheme.error);
    final mutedStyle = textTheme.bodyLarge?.copyWith(
      color: scheme.onSurfaceVariant,
    );

    // A gone account stays in the list as its own entry, so the dropdown can
    // show it; "the account I used last" or another account replaces it.
    final goneAccountId = problems.account ? _accountId : null;
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? l10n.shortcutEditTitle : l10n.shortcutNewTitle),
        actions: [
          if (_editing)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.shortcutDelete,
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextField(
              controller: _label,
              autofocus: !_editing,
              enabled: !_saving,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [
                LengthLimitingTextInputFormatter(maxShortcutLabelLength),
              ],
              decoration: InputDecoration(
                labelText: l10n.shortcutLabelLabel,
                helperText: l10n.shortcutLabelHelper(maxShortcutLabelLength),
                helperMaxLines: 2,
                errorText: _triedToSave && labelEmpty
                    ? l10n.shortcutLabelRequired
                    : null,
              ),
            ),
            const SizedBox(height: 16),
            SegmentedButton<EntryType>(
              segments: [
                ButtonSegment(
                  value: EntryType.expense,
                  label: Text(l10n.entryTypeExpense),
                ),
                ButtonSegment(
                  value: EntryType.income,
                  label: Text(l10n.entryTypeIncome),
                ),
              ],
              selected: {_type},
              onSelectionChanged: _saving
                  ? null
                  : (value) => setState(() => _type = value.first),
            ),
            const SizedBox(height: 24),
            Semantics(
              header: true,
              child: Text(l10n.shortcutFillsIn, style: textTheme.titleMedium),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              key: ValueKey('shortcut-account-$_accountId-${problems.account}'),
              initialValue: _accountId,
              isExpanded: true,
              decoration: InputDecoration(
                labelText: l10n.shortcutAccountLabel,
                errorText: _triedToSave && problems.account ? replace : null,
              ),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(l10n.shortcutAccountAny),
                ),
                for (final Account a in usable)
                  DropdownMenuItem<String?>(
                    value: a.id,
                    child: Text(a.name, overflow: TextOverflow.ellipsis),
                  ),
                if (goneAccountId != null)
                  DropdownMenuItem<String?>(
                    value: goneAccountId,
                    child: Text(l10n.shortcutGoneValue, style: goneStyle),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _accountId = value),
            ),
            const SizedBox(height: 16),
            _PickerField(
              label: l10n.shortcutCategoryLabel,
              enabled: !_saving,
              onTap: () => _pickCategory(problems.category),
              onClear: _categoryId == null
                  ? null
                  : () => setState(() => _categoryId = null),
              clearTooltip: l10n.shortcutClear,
              errorText: _triedToSave && problems.category ? replace : null,
              child: problems.category
                  ? Text(l10n.shortcutGoneValue, style: goneStyle)
                  : (category == null
                        ? Text(l10n.shortcutCategoryChoose, style: mutedStyle)
                        : Row(
                            children: [
                              CategoryAvatar(category, size: 24),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  category.label,
                                  style: textTheme.bodyLarge,
                                ),
                              ),
                            ],
                          )),
            ),
            const SizedBox(height: 16),
            _PickerField(
              label: l10n.shortcutMerchantLabel,
              enabled: !_saving,
              onTap: () => _pickMerchant(problems.merchant),
              onClear: _merchantId == null && _newMerchantName == null
                  ? null
                  : () => setState(() {
                      _merchantId = null;
                      _newMerchantName = null;
                    }),
              clearTooltip: l10n.shortcutClear,
              errorText: _triedToSave && problems.merchant ? replace : null,
              child: problems.merchant
                  ? Text(l10n.shortcutGoneValue, style: goneStyle)
                  : Text(
                      _newMerchantName ??
                          lookups.merchantById(_merchantId)?.name ??
                          l10n.shortcutMerchantChoose,
                      style: _newMerchantName == null && _merchantId == null
                          ? mutedStyle
                          : textTheme.bodyLarge,
                    ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _note,
              enabled: !_saving,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(200)],
              decoration: InputDecoration(labelText: l10n.shortcutNoteLabel),
            ),
            const SizedBox(height: 16),
            _PickerField(
              label: l10n.shortcutTagsLabel,
              enabled: !_saving,
              onTap: _pickTags,
              onClear: _tagIds.isEmpty || problems.tagIds.isNotEmpty
                  ? null
                  : () => setState(() => _tagIds = []),
              clearTooltip: l10n.shortcutClear,
              errorText: _triedToSave && problems.tagIds.isNotEmpty
                  ? replace
                  : null,
              child: _tagIds.isEmpty
                  ? Text(l10n.shortcutTagsChoose, style: mutedStyle)
                  : Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final id in _tagIds)
                          _tagChip(l10n, lookups, id, problems),
                      ],
                    ),
            ),
            if (problems.tagIds.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: _saving
                      ? null
                      : () => setState(() {
                          _tagIds = [
                            for (final id in _tagIds)
                              if (!problems.tagIds.contains(id)) id,
                          ];
                        }),
                  child: Text(l10n.resolveRemoveTags),
                ),
              ),
            if (_saveFailed)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  l10n.shortcutSaveError,
                  style: textTheme.bodyMedium?.copyWith(color: scheme.error),
                ),
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : () => _save(problems),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(l10n.shortcutSave),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _tagChip(
    AppLocalizations l10n,
    LookupsController lookups,
    String id,
    ShortcutProblems problems,
  ) {
    final gone = problems.tagIds.contains(id);
    final tag = lookups.tagById(id);
    return Chip(
      avatar: gone ? null : ColorDot(parseHexColor(tag?.color)),
      label: Text(
        gone ? l10n.shortcutGoneValue : (tag?.name ?? l10n.entryTagUnknown),
        style: gone
            ? TextStyle(color: Theme.of(context).colorScheme.error)
            : null,
      ),
      visualDensity: VisualDensity.compact,
    );
  }
}

/// A tappable field that opens a picker, like the ones on the entry form, with
/// an optional "remove" button.
class _PickerField extends StatelessWidget {
  const _PickerField({
    required this.label,
    required this.enabled,
    required this.onTap,
    required this.onClear,
    required this.clearTooltip,
    required this.child,
    this.errorText,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  final String clearTooltip;
  final Widget child;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: enabled ? onTap : null,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          errorText: errorText,
          errorMaxLines: 2,
          suffixIcon: onClear == null
              ? const Icon(Icons.arrow_drop_down)
              : IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: clearTooltip,
                  onPressed: enabled ? onClear : null,
                ),
        ),
        child: child,
      ),
    );
  }
}

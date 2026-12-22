import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/notification_mask.dart';
import '../l10n/app_localizations.dart';
import '../security/safe_logger.dart';
import '../state/accounts_controller.dart';
import '../state/drafts_controller.dart';
import '../state/entries_controller.dart';
import '../state/notification_reader_controller.dart';
import 'category_picker_screen.dart';
import 'widgets/bottom_actions.dart';
import 'widgets/category_avatar.dart';
import 'widgets/destructive.dart';
import 'widgets/leave_guard.dart';
import 'widgets/section_heading.dart';
import 'widgets/type_tabs.dart';

/// Creates or changes one mask of a watched app (decision Q25), with a test box
/// that shows what the mask reads from an example before it is saved.
class NotificationMaskEditorScreen extends StatefulWidget {
  const NotificationMaskEditorScreen({
    super.key,
    required this.package,
    this.maskId,
  });

  final String package;

  /// Changes this mask instead of making a new one.
  final String? maskId;

  @override
  State<NotificationMaskEditorScreen> createState() =>
      _NotificationMaskEditorScreenState();
}

class _NotificationMaskEditorScreenState
    extends State<NotificationMaskEditorScreen> {
  final _title = TextEditingController();
  final _text = TextEditingController();
  final _exampleTitle = TextEditingController();
  final _exampleText = TextEditingController();
  EntryType _type = EntryType.expense;
  String? _accountId;
  String? _categoryId;
  bool _triedToSave = false;
  bool _saving = false;
  List<String> _recent = const [];

  static const _amountTag = '{amount}';
  static const _merchantTag = '{merchant}';

  @override
  void initState() {
    super.initState();
    final controller = context.read<NotificationReaderController>();
    for (final m in controller.masksOf(widget.package)) {
      if (m.id != widget.maskId) continue;
      _title.text = m.titlePattern ?? '';
      _text.text = m.textPattern ?? '';
      _type = m.type;
      _accountId = m.accountId;
      _categoryId = m.categoryId;
    }
    for (final c in [_title, _text, _exampleTitle, _exampleText]) {
      c.addListener(() => setState(() {}));
    }
    context
        .read<DraftsController>()
        .sourceTextsOf(widget.package)
        .then((texts) {
          if (mounted) setState(() => _recent = texts);
        })
        .catchError((Object e, StackTrace s) {
          SafeLogger.instance.log(LogEvent.uiError, error: e, stack: s);
        });
  }

  @override
  void dispose() {
    for (final c in [_title, _text, _exampleTitle, _exampleText]) {
      c.dispose();
    }
    super.dispose();
  }

  NotificationMask get _mask => NotificationMask(
    id: widget.maskId ?? 'new',
    package: widget.package,
    position: 0,
    type: _type,
    titlePattern: _title.text,
    textPattern: _text.text,
    accountId: _accountId,
  );

  String? _problemText(AppLocalizations l10n) {
    switch (checkMaskPatterns(_title.text, _text.text)) {
      case null:
        return null;
      case MaskProblem.empty:
        return l10n.maskProblemEmpty;
      case MaskProblem.twoAmounts:
        return l10n.maskProblemTwoAmounts(_amountTag);
      case MaskProblem.twoMerchants:
        return l10n.maskProblemTwoMerchants(_merchantTag);
      case MaskProblem.unknownPlaceholder:
        return l10n.maskProblemUnknown(_amountTag, _merchantTag);
    }
  }

  /// The result line of the test box, or null while there is no example.
  String? _testResult(AppLocalizations l10n, AccountsController accounts) {
    if (_exampleTitle.text.trim().isEmpty && _exampleText.text.trim().isEmpty) {
      return null;
    }
    final reading = readWithMask(_mask, _exampleTitle.text, _exampleText.text);
    if (reading == null) return l10n.maskTestNoMatch;
    var amount = l10n.maskTestNothing;
    final amountText = reading.amountText;
    if (amountText != null) {
      final currency =
          reading.currency ??
          (_accountId == null
              ? null
              : accounts.accountById(_accountId!)?.currency) ??
          accounts.familyCurrency;
      final cents = notificationAmountCents(amountText, currency);
      if (cents != null) amount = accounts.money.format(Money(cents, currency));
    }
    return l10n.maskTestResult(
      amount,
      reading.merchant ?? l10n.maskTestNothing,
    );
  }

  void _useExample(String source) {
    final lines = source.split('\n');
    _exampleTitle.text = lines.first;
    _exampleText.text = lines.skip(1).join('\n');
  }

  Future<void> _pickCategory() async {
    final picked = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => CategoryPickerScreen(selectedId: _categoryId),
      ),
    );
    if (picked != null && mounted) setState(() => _categoryId = picked);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _triedToSave = true);
    if (_problemText(l10n) != null) return;
    final controller = context.read<NotificationReaderController>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final draft = NotificationMaskDraft(
      type: _type,
      titlePattern: _title.text,
      textPattern: _text.text,
      accountId: _accountId,
      categoryId: _categoryId,
    );
    setState(() => _saving = true);
    try {
      final id = widget.maskId;
      if (id == null || !await controller.updateMask(id, draft)) {
        await controller.createMask(widget.package, draft);
      }
    } catch (e, s) {
      SafeLogger.instance.log(LogEvent.uiError, error: e, stack: s);
      if (mounted) setState(() => _saving = false);
      messenger.showSnackBar(SnackBar(content: Text(l10n.maskSaveError)));
      return;
    }
    navigator.pop();
  }

  Future<void> _delete() async {
    final id = widget.maskId;
    if (id == null) return;
    final l10n = AppLocalizations.of(context);
    final navigator = Navigator.of(context);
    final controller = context.read<NotificationReaderController>();
    final confirmed = await confirmDestructive(
      context,
      title: l10n.maskDeleteConfirmTitle,
      body: l10n.maskDeleteConfirmBody,
      action: l10n.maskDelete,
    );
    if (!confirmed) return;
    await controller.deleteMask(id);
    navigator.pop();
  }

  /// What a save would keep, for [LeaveGuard] (the example is only for trying).
  String _formState() =>
      [_title.text, _text.text, _type.name, _accountId, _categoryId].join('\n');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accounts = context.watch<AccountsController>();
    final entries = context.watch<EntriesController>();
    final usable = [
      for (final a in accounts.added)
        if (!a.isGone) a,
    ];
    final category = [
      for (final c in entries.categories)
        if (c.id == _categoryId) c,
    ].firstOrNull;
    final result = _testResult(l10n, accounts);
    final problem = _triedToSave ? _problemText(l10n) : null;
    return LeaveGuard(
      saving: _saving,
      fields: [_title, _text],
      current: _formState,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.maskId == null ? l10n.maskNewTitle : l10n.maskEditTitle,
          ),
          actions: [
            if (widget.maskId != null)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: l10n.maskDelete,
                onPressed: _saving ? null : _delete,
              ),
          ],
        ),
        body: SafeArea(
          child: WithBottomActions(
            // Pinned under the form, above the keyboard (issue #87, U8).
            actions: BottomActions(
              primary: FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(l10n.maskSave),
              ),
            ),
            content: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  l10n.maskEditorHelp(_amountTag, _merchantTag),
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _title,
                  decoration: InputDecoration(labelText: l10n.maskTitleLabel),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _text,
                  minLines: 1,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: l10n.maskTextLabel,
                    errorText: problem,
                    errorMaxLines: 3,
                  ),
                ),
                const SizedBox(height: 16),
                SectionHeading(l10n.maskTypeLabel),
                const SizedBox(height: 8),
                TypeTabs(
                  withTransfer: false,
                  selected: _type,
                  onChanged: _saving
                      ? null
                      : (type) => setState(() => _type = type),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String?>(
                  initialValue: usable.any((a) => a.id == _accountId)
                      ? _accountId
                      : null,
                  isExpanded: true,
                  decoration: InputDecoration(labelText: l10n.maskAccountLabel),
                  items: [
                    DropdownMenuItem<String?>(
                      child: Text(l10n.maskAccountNone),
                    ),
                    for (final a in usable)
                      DropdownMenuItem<String?>(
                        value: a.id,
                        child: Text(a.name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (v) => setState(() => _accountId = v),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: entries.categories.isEmpty ? null : _pickCategory,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: l10n.maskCategoryLabel,
                      suffixIcon: _categoryId == null
                          ? const Icon(Icons.arrow_drop_down)
                          : IconButton(
                              icon: const Icon(Icons.close),
                              tooltip: l10n.maskCategoryNone,
                              onPressed: () =>
                                  setState(() => _categoryId = null),
                            ),
                    ),
                    // The same size and icon as the category on the other forms.
                    child: Row(
                      children: [
                        if (category != null) ...[
                          CategoryAvatar(category, size: 24),
                          const SizedBox(width: 12),
                        ],
                        Expanded(
                          child: Text(
                            category?.label ?? l10n.maskCategoryNone,
                            style: textTheme.bodyLarge,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                SectionHeading(l10n.maskTestHeading),
                if (_recent.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(l10n.maskTestRecent, style: textTheme.bodySmall),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final r in _recent)
                        ActionChip(
                          label: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 260),
                            child: Text(
                              r.replaceAll('\n', ' · '),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          onPressed: () => _useExample(r),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                TextField(
                  controller: _exampleTitle,
                  decoration: InputDecoration(
                    labelText: l10n.maskTestTitleLabel,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _exampleText,
                  minLines: 1,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: l10n.maskTestTextLabel,
                  ),
                ),
                if (result != null) ...[
                  const SizedBox(height: 12),
                  Text(result, style: textTheme.bodyLarge),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

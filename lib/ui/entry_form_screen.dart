import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../domain/account.dart';
import '../domain/amount_input.dart';
import '../domain/date_period.dart';
import '../domain/money.dart';
import '../domain/entry.dart';
import '../domain/sure_date_format.dart';
import '../l10n/app_localizations.dart';
import '../security/safe_logger.dart';
import '../state/accounts_controller.dart';
import '../state/entries_controller.dart';
import 'accounts_setup_screen.dart';
import 'category_picker_screen.dart';
import 'entry_actions.dart';
import 'l10n_text.dart';

/// The entry form (plan 13, screen 4): expense or income, amount, account,
/// category (plain list), date and note. Transfers, merchant and tags come
/// later. It makes a new entry, or (with [editLocalId]) changes an existing
/// one, which can also be deleted from here.
///
/// Saving writes the entry to the phone's database first and only then says
/// "Saved". The form closes at once; the send to Sure continues in the
/// background and its result appears as a message on the home screen.
class EntryFormScreen extends StatefulWidget {
  const EntryFormScreen({
    super.key,
    this.initialAccountId,
    this.editLocalId,
    this.fromServerVersion = false,
  });

  /// Preselects this account (tapped on the home screen). Otherwise the last
  /// used account is preselected.
  final String? initialAccountId;

  /// Changes this entry instead of making a new one.
  final String? editLocalId;

  /// With [editLocalId]: start from the version the server holds instead of the
  /// phone's own (plan 7, "Edit").
  final bool fromServerVersion;

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _amountFocus = FocusNode();

  EntryType _type = EntryType.expense;
  String? _accountId;
  String? _categoryId;
  late DateTime _date;
  bool _saving = false;
  bool _triedToSave = false;
  bool _saveFailed = false;

  // Editing an existing entry.
  Entry? _original;
  bool _prefilled = false;

  /// The name the entry had when it was made without a note (the category's
  /// name). If the note is still that text when saving, it follows the
  /// category the user picks now.
  String? _initialAutoName;

  bool get _editing => widget.editLocalId != null;

  @override
  void initState() {
    super.initState();
    _date = _today();
    // A fresh field repaints its error text while the user corrects it.
    _amount.addListener(() {
      if (_triedToSave) setState(() {});
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_editing && !_prefilled) {
      _prefilled = true;
      final entries = context.read<EntriesController>();
      final entry = entries.findEntry(widget.editLocalId);
      if (entry != null) _prefillFrom(entry, entries);
    }
  }

  void _prefillFrom(Entry entry, EntriesController entries) {
    _original = entry;
    final money = context.read<AccountsController>().money;
    final server = widget.fromServerVersion ? entry.serverVersion : null;
    final cents = server?.amountCents ?? entry.amountCents;
    final currency = server?.currency ?? entry.currency;
    _type = (server?.income ?? entry.isIncome)
        ? EntryType.income
        : EntryType.expense;
    _accountId = server?.accountId ?? entry.accountId;
    _categoryId = server?.categoryId ?? entry.categoryId;
    _date =
        parseIsoDate(server?.date ?? entry.date) ??
        (parseIsoDate(entry.date) ?? _today());
    final name = server?.name ?? entry.name;
    _amount.text = money.editable(Money(cents, currency));
    _note.text = name;
    final categoryName = entries.categoryPlainName(
      server?.categoryId ?? entry.categoryId,
    );
    _initialAutoName = name == categoryName ? name : null;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// The accounts an entry can go to: the chosen ones the server still has.
  /// An entry that is being changed keeps its own account in the list even when
  /// the user stopped showing that account on the home screen.
  List<Account> _usable(AccountsController accounts) {
    final list = [
      for (final a in accounts.shown)
        if (!a.isGone) a,
    ];
    final own = _original == null
        ? null
        : accounts.accountById(_accountId ?? _original!.accountId);
    if (own != null && !own.isGone && !list.any((a) => a.id == own.id)) {
      list.add(own);
    }
    return list;
  }

  /// The account in use: what the user picked, else the one that was tapped,
  /// else the last used one, else the first.
  Account? _selectedAccount(List<Account> usable, EntriesController entries) {
    Account? byId(String? id) {
      for (final a in usable) {
        if (a.id == id) return a;
      }
      return null;
    }

    return byId(_accountId) ??
        byId(widget.initialAccountId) ??
        byId(entries.lastUsedAccountId) ??
        (usable.isEmpty ? null : usable.first);
  }

  Future<void> _pickCategory() async {
    final picked = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => CategoryPickerScreen(selectedId: _categoryId),
      ),
    );
    if (picked != null && mounted) setState(() => _categoryId = picked);
  }

  Future<void> _pickDate() async {
    final today = _today();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(today.year - 20),
      lastDate: DateTime(today.year + 5, 12, 31),
    );
    if (picked != null && mounted) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day));
    }
  }

  String? _amountError(AppLocalizations l10n, Account? account) {
    if (!_triedToSave) return null;
    final currency = account?.currency ?? 'EUR';
    final parsed = parseAmount(_amount.text, currency);
    final problem = parsed.problem;
    return problem == null ? null : amountProblemText(l10n, problem, currency);
  }

  Future<void> _save(EntriesController entries, Account? account) async {
    setState(() {
      _triedToSave = true;
      _saveFailed = false;
    });
    final category = [
      for (final c in entries.categories)
        if (c.id == _categoryId) c,
    ].firstOrNull;
    if (account == null) return;
    final parsed = parseAmount(_amount.text, account.currency);
    if (parsed.cents == null || category == null) return;

    // Everything the message after the save needs, taken before the form
    // closes (the form's own context is gone by then).
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    // An entry that was named after its category follows a new category.
    final original = _original;
    final note = _editing && _note.text.trim() == _initialAutoName
        ? ''
        : _note.text;
    final draft = EntryDraft(
      type: _type,
      accountId: account.id,
      currency: account.currency,
      amountCents: parsed.cents!,
      date: isoDate(_date),
      categoryId: category.id,
      name: resolveEntryName(note: note, categoryName: category.name)!,
    );

    // Nothing changed: nothing to save, nothing to send.
    if (original != null &&
        !widget.fromServerVersion &&
        original.syncState != SyncState.needsAttention &&
        draft.type == original.type &&
        draft.accountId == original.accountId &&
        draft.amountCents == original.amountCents &&
        draft.date == original.date &&
        draft.categoryId == original.categoryId &&
        draft.name == original.name) {
      navigator.pop();
      return;
    }

    setState(() => _saving = true);
    final Future<SendReport> sending;
    try {
      if (_editing) {
        final result = await entries.saveEdit(widget.editLocalId!, draft);
        if (!result.saved) {
          if (mounted) {
            setState(() => _saving = false);
            messenger
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text(l10n.entryNotEditable)));
          }
          return;
        }
        sending = result.sending;
      } else {
        sending = (await entries.save(draft)).sending;
      }
    } catch (e) {
      // Not in the database: do NOT say "Saved". The form stays as it is.
      SafeLogger.instance.log(LogEvent.uiError, error: e);
      if (mounted) {
        setState(() {
          _saving = false;
          _saveFailed = true;
        });
      }
      return;
    }

    // In the database. Only now is it "Saved".
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(l10n.entrySavedSending),
          duration: const Duration(seconds: 30),
        ),
      );
    final report = await sending;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(sendReportText(l10n, report)),
          duration: Duration(seconds: report.isSent ? 4 : 10),
          showCloseIcon: !report.isSent,
        ),
      );
  }

  Future<void> _delete() async {
    final entry = _original;
    if (entry == null) return;
    final confirmed = await confirmDelete(context, entry);
    if (!confirmed || !mounted) return;
    final navigator = Navigator.of(context);
    // `deleteEntryAndTell` takes what it needs from the context before it waits
    // for anything, so the form can close right away.
    unawaited(deleteEntryAndTell(context, entry));
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accounts = context.watch<AccountsController>();
    final entries = context.watch<EntriesController>();
    final usable = _usable(accounts);
    final account = _selectedAccount(usable, entries);
    final today = _today();
    final yesterday = today.subtract(const Duration(days: 1));
    final category = [
      for (final c in entries.categories)
        if (c.id == _categoryId) c,
    ].firstOrNull;
    final scheme = Theme.of(context).colorScheme;

    if (usable.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.entryTitle)),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.entryNoAccountsTitle, style: textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(l10n.entryNoAccountsBody),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(context).pushReplacement(
                  MaterialPageRoute<void>(
                    builder: (_) => const AccountsSetupScreen(),
                  ),
                ),
                child: Text(l10n.homeChooseAccounts),
              ),
            ],
          ),
        ),
      );
    }

    if (_editing && _original == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.entryEditTitle)),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.entryGoneTitle, style: textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(l10n.entryGoneBody),
            ],
          ),
        ),
      );
    }

    final currency = account!.currency;
    final money = accounts.money;
    return Scaffold(
      appBar: AppBar(
        title: Text(_editing ? l10n.entryEditTitle : l10n.entryTitle),
        actions: [
          if (_editing && _original != null)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: l10n.entryDelete,
              onPressed: _saving ? null : _delete,
            ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.fromServerVersion)
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(l10n.entryFromServerNote),
              ),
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
            const SizedBox(height: 16),
            TextField(
              controller: _amount,
              focusNode: _amountFocus,
              autofocus: true,
              enabled: !_saving,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                LengthLimitingTextInputFormatter(20),
              ],
              style: textTheme.headlineMedium,
              decoration: InputDecoration(
                labelText: l10n.entryAmountLabel,
                suffixText: money.symbolFor(currency),
                errorText: _amountError(l10n, account),
                errorMaxLines: 3,
              ),
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              initialValue: account.id,
              key: ValueKey('account-${account.id}'),
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.entryAccountLabel),
              items: [
                for (final a in usable)
                  DropdownMenuItem(
                    value: a.id,
                    child: Text(a.name, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _saving
                  ? null
                  : (value) => setState(() => _accountId = value),
            ),
            if (_original?.serverId != null &&
                account.id != _original!.accountId)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(l10n.entryMoveNote, style: textTheme.bodySmall),
              ),
            const SizedBox(height: 16),
            if (entries.categories.isEmpty)
              _NoCategories(
                title: l10n.entryNoCategoriesTitle,
                body: l10n.entryNoCategoriesBody,
              )
            else
              InkWell(
                onTap: _saving ? null : _pickCategory,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: l10n.entryCategoryLabel,
                    suffixIcon: const Icon(Icons.arrow_drop_down),
                    errorText: _triedToSave && category == null
                        ? l10n.entryCategoryRequired
                        : null,
                  ),
                  child: Text(
                    category?.label ?? l10n.entryCategoryChoose,
                    style: category == null
                        ? textTheme.bodyLarge?.copyWith(
                            color: scheme.onSurfaceVariant,
                          )
                        : textTheme.bodyLarge,
                  ),
                ),
              ),
            const SizedBox(height: 16),
            Text(l10n.entryDateLabel, style: textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ChoiceChip(
                  label: Text(l10n.entryDateToday),
                  selected: _date == today,
                  onSelected: _saving
                      ? null
                      : (_) => setState(() => _date = today),
                ),
                ChoiceChip(
                  label: Text(l10n.entryDateYesterday),
                  selected: _date == yesterday,
                  onSelected: _saving
                      ? null
                      : (_) => setState(() => _date = yesterday),
                ),
                OutlinedButton.icon(
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text(formatSureDate(_date, entries.dateFormat)),
                  onPressed: _saving ? null : _pickDate,
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _note,
              enabled: !_saving,
              textCapitalization: TextCapitalization.sentences,
              inputFormatters: [LengthLimitingTextInputFormatter(200)],
              decoration: InputDecoration(
                labelText: l10n.entryNoteLabel,
                helperText: l10n.entryNoteHelper,
                helperMaxLines: 2,
              ),
            ),
            if (_saveFailed)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  l10n.entrySaveError,
                  style: textTheme.bodyMedium?.copyWith(color: scheme.error),
                ),
              ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed: _saving ? null : () => _save(entries, account),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(_saving ? l10n.entrySaving : l10n.entrySave),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoCategories extends StatelessWidget {
  const _NoCategories({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(body, style: textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

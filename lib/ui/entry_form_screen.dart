import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../domain/account.dart';
import '../domain/amount_input.dart';
import '../domain/category.dart';
import '../domain/date_period.dart';
import '../domain/draft.dart';
import '../domain/entry.dart';
import '../domain/merchant.dart';
import '../domain/merchant_match.dart';
import '../domain/money.dart';
import '../domain/note_suggestions.dart';
import '../domain/quick_categories.dart';
import '../domain/shortcut.dart';
import '../domain/similar_entry.dart';
import '../domain/split_lines.dart';
import '../domain/sure_date_format.dart';
import '../domain/transfer.dart';
import '../l10n/app_localizations.dart';
import '../security/safe_logger.dart';
import '../state/accounts_controller.dart';
import '../state/connection_controller.dart';
import '../state/drafts_controller.dart';
import '../state/entries_controller.dart';
import '../state/lookups_controller.dart';
import 'accounts_setup_screen.dart';
import 'category_picker_screen.dart';
import 'entry_actions.dart';
import 'l10n_text.dart';
import 'merchant_picker_screen.dart';
import 'panes.dart';
import 'split_editor.dart';
import 'tag_picker_screen.dart';
import 'widgets/bottom_actions.dart';
import 'widgets/category_avatar.dart';
import 'widgets/destructive.dart';
import 'widgets/info_button.dart';
import 'widgets/leave_guard.dart';
import 'widgets/section_heading.dart';
import 'widgets/split_rows.dart';
import 'widgets/type_tabs.dart';

/// The entry form (plan 13, screen 4): expense or income, amount, account,
/// category, date, merchant, note (with earlier notes as suggestions) and tags,
/// or a transfer between two accounts (no category, merchant or tags). It makes
/// a new entry, or (with [editLocalId]; for a transfer either of its halves)
/// changes an existing one, which can also be deleted from here.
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
    this.prefill,
    this.draftId,
  });

  /// Preselects this account (tapped on the home screen). Otherwise the last
  /// used account is preselected.
  final String? initialAccountId;

  /// Changes this entry instead of making a new one.
  final String? editLocalId;

  /// With [editLocalId]: start from the version the server holds instead of the
  /// phone's own (plan 7, "Edit").
  final bool fromServerVersion;

  /// A new entry that starts filled in by a shortcut (M8). Everything in it was
  /// checked: nothing points at something that is gone. The cursor is in the
  /// amount field, so only the amount has to be typed.
  final ShortcutPrefill? prefill;

  /// A draft to finish (decision Q25). "Save" makes the entry and removes the
  /// draft in one database transaction; "Save as draft" keeps it a draft.
  final String? draftId;

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _amountFocus = FocusNode();

  EntryType _type = EntryType.expense;
  String? _accountId;

  /// The account a transfer goes to (the form's "account" is then the one the
  /// money leaves).
  String? _toAccountId;
  String? _categoryId;
  String? _merchantId;

  /// A merchant the user typed that the server does not have yet.
  String? _newMerchantName;

  /// Issue #60: a draft made from a notification whose merchant is not on the
  /// server under that exact name. Null once the user picks a merchant.
  _MerchantSuggestion? _suggestion;

  /// Issue #95: the user closed the box that offers an earlier entry's
  /// category, note and tags.
  bool _similarDismissed = false;
  Set<String> _tagIds = {};
  late DateTime _date;
  bool _saving = false;
  bool _triedToSave = false;

  /// Issue #58/#69: the entry is split between accounts, or null. Each row is
  /// an account and its part of the total in the main amount field; the first
  /// row's account is [_accountId]. One ordinary entry is made per row, with
  /// the same date, category, merchant, tags and note.
  SplitEditor? _accountSplit;
  bool _saveFailed = false;

  /// "Save as draft" was tapped: a typed amount must be valid.
  bool _triedDraft = false;

  /// The draft being finished, if any.
  Draft? _draft;

  /// The draft's amount, kept while the chosen account has another currency
  /// (it is then shown as a hint, never read in the wrong currency).
  Money? _draftMoney;

  // Editing an existing entry.
  Entry? _original;

  /// With a transfer being edited: both halves ([_original] is its out half).
  Transfer? _transfer;

  /// The entry opened is half of a transfer whose other half is not on the
  /// phone: such a transfer cannot be changed (only deleted).
  bool _oneHalf = false;
  bool _prefilled = false;

  /// The name the entry had when it was made without a note (the category's
  /// name). If the note is still that text when saving, it follows the
  /// category the user picks now.
  String? _initialAutoName;

  /// The rows of a split entry, or null while the entry has one category.
  SplitEditor? _split;

  bool get _editing => widget.editLocalId != null;

  /// The form makes or changes a transfer (M7).
  bool get _isTransfer => _type.isTransfer;

  /// A split by account is only for a new expense or income (not for a
  /// transfer or a change of an entry).
  bool get _accountSplitting =>
      _accountSplit != null && !_editing && !_isTransfer;

  @override
  void initState() {
    super.initState();
    _date = _today();
    _applyPrefill(widget.prefill);
    _applyDraft(widget.draftId);
    // A fresh field repaints its error text while the user corrects it.
    _amount.addListener(() {
      // The last split row follows the total until the user types there.
      _split?.recompute();
      _accountSplit?.recompute();
      if (_split != null ||
          _accountSplit != null ||
          _triedToSave ||
          _triedDraft ||
          _draftMoney != null) {
        setState(() {});
      }
    });
    // The suggestions under the note follow what is typed.
    _note.addListener(() => setState(() {}));
  }

  /// What a shortcut fills in (plan 14, M8). Before the listeners below are
  /// added, so setting the note does not ask for a repaint during `initState`.
  void _applyPrefill(ShortcutPrefill? prefill) {
    if (prefill == null || _editing) return;
    _type = prefill.type;
    _accountId = prefill.accountId;
    _toAccountId = prefill.toAccountId;
    _categoryId = prefill.categoryId;
    _merchantId = prefill.merchantId;
    _newMerchantName = prefill.newMerchantName;
    _tagIds = {...prefill.tagIds};
    _note.text = prefill.note ?? '';
    // An amount comes selected: typing a new one replaces it, Save keeps it.
    final cents = prefill.amountCents;
    final account = prefill.accountId == null
        ? null
        : context.read<AccountsController>().accountById(prefill.accountId!);
    if (cents != null && account != null) {
      final text = context.read<AccountsController>().money.editable(
        Money(cents, account.currency),
      );
      _amount.value = TextEditingValue(
        text: text,
        selection: TextSelection(baseOffset: 0, extentOffset: text.length),
      );
    }
  }

  /// What a draft holds (decision Q25). The amount is only put in the field
  /// when the account has the draft's currency; an account in that currency is
  /// chosen when the draft names none.
  void _applyDraft(String? id) {
    if (id == null || _editing) return;
    final draft = context.read<DraftsController>().byId(id);
    if (draft == null) return;
    _draft = draft;
    final c = draft.content;
    final accounts = context.read<AccountsController>();
    final entries = context.read<EntriesController>();
    _type = c.type == EntryType.transferIn ? EntryType.transferOut : c.type;
    _toAccountId = c.toAccountId;
    _categoryId = c.categoryId;
    _merchantId = c.merchantId;
    _newMerchantName = c.newMerchantName;
    final typed = _newMerchantName;
    if (_merchantId == null && typed != null) {
      final merchants = context.read<LookupsController>().merchants;
      final known = merchantNamed(merchants, typed);
      if (known != null) {
        _merchantId = known.id;
        _newMerchantName = null;
      } else {
        // Not an exact match: offer the look-alikes, best one chosen (the
        // original name stays one tap away).
        final like = similarMerchants(merchants, typed);
        if (like.isNotEmpty) {
          _suggestion = _MerchantSuggestion(typed, [
            for (final m in like) m.merchant.id,
          ]);
          _merchantId = like.first.merchant.id;
          _newMerchantName = null;
        }
      }
    }
    _tagIds = {...c.tagIds};
    _note.text = c.note ?? '';
    _date = parseIsoDate(c.date) ?? _today();

    final usable = [
      for (final a in accounts.added)
        if (!a.isGone) a,
    ];
    Account? pick(String? accountId) {
      for (final a in usable) {
        if (a.id == accountId) return a;
      }
      return null;
    }

    final cents = c.amountCents;
    final currency = c.currency;
    var account = pick(c.accountId);
    if (account == null && currency != null) {
      final last = pick(entries.lastUsedAccountId);
      account = last?.currency == currency
          ? last
          : usable.where((a) => a.currency == currency).firstOrNull;
    }
    _accountId = account?.id ?? c.accountId;
    if (cents != null && currency != null) {
      final money = Money(cents, currency);
      if (account?.currency == currency) {
        _amount.text = accounts.money.editable(money);
      } else {
        _draftMoney = money;
      }
    }

    // Issue #69: the draft's split by account comes back as it was left. An
    // account that is gone (or in another currency than the first) is left
    // empty, an amount in another currency too: the user chooses again. Also
    // when the first account is gone and no other one could take its place:
    // the rows come back with an empty first row, so saving the draft again
    // never loses them.
    final parts = c.accountSplit;
    if (parts != null && parts.isNotEmpty && !c.type.isTransfer) {
      final firstId = account?.id;
      final rowCurrency =
          account?.currency ??
          currency ??
          parts.map((p) => p.currency).nonNulls.firstOrNull ??
          [for (final p in parts.skip(1)) pick(p.id)?.currency]
              .nonNulls
              .firstOrNull;
      _accountSplit = _makeSplit(
        parts: [
          for (var i = 0; i < parts.length; i++)
            (
              i == 0
                  ? firstId
                  : rowCurrency != null &&
                        pick(parts[i].id)?.currency == rowCurrency &&
                        parts[i].id != firstId &&
                        !parts.take(i).skip(1).any((p) => p.id == parts[i].id)
                  ? parts[i].id
                  : null,
              rowCurrency != null && parts[i].currency == rowCurrency
                  ? parts[i].amountCents
                  : null,
            ),
        ],
      );
    }

    // The same for a split by category: a category that is gone comes back
    // empty, an amount in another currency than the account's too.
    final categoryParts = c.categorySplit;
    if (categoryParts != null && _accountSplit == null && !c.type.isTransfer) {
      final known = {for (final cat in entries.categories) cat.id};
      _split = _makeSplit(
        parts: [
          for (final p in categoryParts)
            (
              known.contains(p.id) ? p.id : null,
              account != null && p.currency == account.currency
                  ? p.amountCents
                  : null,
            ),
        ],
      );
    }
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
    if (entry.isTransferHalf) {
      _prefillTransfer(entry, entries);
      return;
    }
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
    _merchantId = server != null ? server.merchantId : entry.merchantId;
    _newMerchantName = server != null ? null : entry.newMerchantName;
    _tagIds = {...(server?.tagIds ?? entry.tagIds)};
    _date =
        parseIsoDate(server?.date ?? entry.date) ??
        (parseIsoDate(entry.date) ?? _today());
    final name = server?.name ?? entry.name;
    _amount.text = money.editable(Money(cents, currency));
    _note.text = name;
    final categoryName = entries.categoryPlainName(
      server?.categoryId ?? entry.categoryId,
    );
    final merchantName =
        context.read<LookupsController>().merchantById(_merchantId)?.name ??
        _newMerchantName;
    final lines = server == null ? entry.splitLines : null;
    if (lines != null) {
      _split = _makeSplit(
        parts: [for (final l in lines) (l.categoryId, l.cents)],
      );
    }
    _initialAutoName =
        name == (lines == null ? categoryName : _splitName(entries, lines)) ||
            name == merchantName
        ? name
        : null;
  }

  /// The chosen account's currency (the amounts of the rows are read in it).
  String _currency() {
    final accounts = context.read<AccountsController>();
    final entries = context.read<EntriesController>();
    return _selectedAccount(_usable(accounts), entries)?.currency ?? 'EUR';
  }

  /// The rows of a split (by category or by account): new (with the category
  /// or account chosen so far in the first row) or made from saved [parts]
  /// (an entry that was split before, or a draft).
  SplitEditor _makeSplit({String? firstChoice, List<(String?, int?)>? parts}) {
    int? total() => parseAmount(_amount.text, _currency()).cents;
    String format(int cents) => context
        .read<AccountsController>()
        .money
        .editable(Money(cents, _currency()));
    void changed() {
      if (mounted) setState(() {});
    }

    return parts == null
        ? SplitEditor(
            onChanged: changed,
            totalCents: total,
            currency: _currency,
            formatCents: format,
            firstChoice: firstChoice,
          )
        : SplitEditor.fromParts(
            parts,
            onChanged: changed,
            totalCents: total,
            currency: _currency,
            formatCents: format,
          );
  }

  /// What an entry without a note is called when it is split: its categories.
  static String _splitName(EntriesController entries, List<SplitLine> lines) {
    final names = <String>[];
    for (final line in lines) {
      final name = entries.categoryPlainName(line.categoryId);
      if (name != null && !names.contains(name)) names.add(name);
    }
    return names.join(' + ');
  }

  void _startSplit() {
    setState(() => _split = _makeSplit(firstChoice: _categoryId));
  }

  /// "X" on a row. With one row left the split is over: the form goes back to
  /// the one category field, keeping that row's category.
  void _removeSplitRow(int index) {
    final split = _split!;
    final ended = split.remove(index);
    if (!ended) return;
    final keep = split.firstChoice;
    split.dispose();
    setState(() {
      _split = null;
      _categoryId = keep ?? _categoryId;
    });
  }

  Future<void> _pickSplitCategory(int index) async {
    final split = _split;
    if (split == null) return;
    final picked = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) =>
            CategoryPickerScreen(selectedId: split.rows[index].choiceId),
      ),
    );
    if (picked != null && mounted && identical(split, _split)) {
      split.setChoice(index, picked);
    }
  }

  /// The split button next to the account field: the first row keeps the
  /// account chosen so far, the second waits for one (issue #69).
  void _startAccountSplit(String firstAccountId) {
    setState(() => _accountSplit = _makeSplit(firstChoice: firstAccountId));
  }

  /// "X" on an account row. With one row left the split is over: the form goes
  /// back to the one account field, keeping that row's account.
  void _removeAccountSplitRow(int index) {
    final split = _accountSplit!;
    final ended = split.remove(index);
    if (index == 0 && split.rows.isNotEmpty) {
      _accountId = split.firstChoice ?? _accountId;
    }
    if (!ended) {
      setState(() {});
      return;
    }
    final keep = split.firstChoice;
    split.dispose();
    setState(() {
      _accountSplit = null;
      _accountId = keep ?? _accountId;
    });
  }

  /// Takes the account split away (a transfer has none).
  void _dropAccountSplit() {
    final split = _accountSplit;
    if (split == null) return;
    _accountId = split.firstChoice ?? _accountId;
    split.dispose();
    _accountSplit = null;
  }

  /// Both halves of a transfer are changed together: the form shows the
  /// transfer, whichever half was opened. With [widget.fromServerVersion] the
  /// opened half's side and the amount, date and note start from what the
  /// server holds.
  void _prefillTransfer(Entry opened, EntriesController entries) {
    final transfer = entries.findTransfer(opened.transferGroupId);
    final out = transfer?.out;
    final into = transfer?.into;
    if (transfer == null || out == null || into == null) {
      // Never fall back to the form of an ordinary entry: saving it would turn
      // the half into an expense or an income.
      _oneHalf = true;
      return;
    }
    final accounts = context.read<AccountsController>();
    final server = widget.fromServerVersion ? opened.serverVersion : null;
    _transfer = transfer;
    _original = out;
    _type = EntryType.transferOut;
    _accountId = opened.type == EntryType.transferOut && server != null
        ? server.accountId
        : out.accountId;
    _toAccountId = opened.type == EntryType.transferIn && server != null
        ? server.accountId
        : into.accountId;
    final cents = server?.amountCents ?? out.amountCents;
    final currency = server?.currency ?? out.currency;
    _date = parseIsoDate(server?.date ?? out.date) ?? _today();
    _amount.text = accounts.money.editable(Money(cents, currency));
    _note.text =
        transfer.typedNote(
          fromName: accounts.accountName(_accountId!),
          toName: accounts.accountName(_toAccountId!),
          name: server?.name,
        ) ??
        '';
  }

  @override
  void dispose() {
    _split?.dispose();
    _accountSplit?.dispose();
    _amount.dispose();
    _note.dispose();
    _amountFocus.dispose();
    super.dispose();
  }

  static DateTime _today() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  /// The accounts an entry can go to: the ones added to the app that the
  /// server still has, whether or not the home screen lists them (issue #42).
  /// An entry that is being changed keeps its own account in the list even when
  /// the user removed that account from the app.
  List<Account> _usable(AccountsController accounts) {
    final list = [
      for (final a in accounts.added)
        if (!a.isGone) a,
    ];
    final own = _original == null
        ? null
        : accounts.accountById(_accountId ?? _original!.accountId);
    if (own != null && !own.isGone && !list.any((a) => a.id == own.id)) {
      list.add(own);
    }
    final target = _transfer?.into == null
        ? null
        : accounts.accountById(_toAccountId ?? _transfer!.into!.accountId);
    if (target != null &&
        !target.isGone &&
        !list.any((a) => a.id == target.id)) {
      list.add(target);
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

  /// The accounts a transfer from [from] can go to: another account in the same
  /// currency (the amount is the same on both sides).
  List<Account> _targets(List<Account> usable, Account from) => [
    for (final a in usable)
      if (a.id != from.id && a.currency == from.currency) a,
  ];

  /// The account the transfer goes to: what the user chose if it is still
  /// possible, else the only possible one, else none yet.
  Account? _selectedTarget(List<Account> targets) {
    for (final a in targets) {
      if (a.id == _toAccountId) return a;
    }
    return targets.length == 1 ? targets.first : null;
  }

  /// "€X left in Groceries" under the category field (issue #18), or null when
  /// the phone knows no budget for this category, month or currency.
  String? _budgetText(
    BuildContext context,
    EntriesController entries,
    Account account,
    EntryCategory? category,
  ) {
    if (category == null || _isTransfer || _type == EntryType.income) {
      return null;
    }
    final left = entries.budgetLeft(
      category.id,
      account.currency,
      isoDate(_date),
      excludeLocalId: widget.editLocalId,
    );
    if (left == null) return null;
    final l10n = AppLocalizations.of(context);
    final amount = context.read<AccountsController>().money.format(
      Money(left.cents.abs(), left.currency),
    );
    return left.cents < 0
        ? l10n.entryBudgetOver(amount, left.categoryName)
        : l10n.entryBudgetLeft(amount, left.categoryName);
  }

  /// A draft's amount goes into the empty amount field as soon as an account
  /// in its currency is chosen.
  void _fillDraftAmount(AccountsController accounts, String? accountId) {
    final pending = _draftMoney;
    if (pending == null || accountId == null) return;
    if (_amount.text.trim().isNotEmpty) return;
    if (accounts.accountById(accountId)?.currency != pending.currency) return;
    _amount.text = accounts.money.editable(pending);
    _draftMoney = null;
  }

  Future<void> _pickCategory() async {
    final picked = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => CategoryPickerScreen(selectedId: _categoryId),
      ),
    );
    if (picked != null && mounted) setState(() => _categoryId = picked);
  }

  /// Sure ignores a blank merchant on a change, so an entry that the server has
  /// and that already has a merchant can only get another one (plan 1).
  bool get _canClearMerchant =>
      _original?.serverId == null || _original?.merchantId == null;

  Future<void> _pickMerchant() async {
    final picked = await Navigator.of(context).push<MerchantPick>(
      MaterialPageRoute(
        builder: (_) => MerchantPickerScreen(
          selectedId: _merchantId,
          newName: _newMerchantName,
          canClear: _canClearMerchant,
        ),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _suggestion = null;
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
      MaterialPageRoute(builder: (_) => TagPickerScreen(selected: _tagIds)),
    );
    if (picked != null && mounted) setState(() => _tagIds = picked);
  }

  /// One chosen tag: its name and colour; a tag the phone does not list is
  /// shown as "Another tag" and a deleted one is marked (never dropped silently).
  Widget _tagChip(AppLocalizations l10n, LookupsController lookups, String id) {
    final tag = lookups.tagById(id);
    final label = tag == null
        ? l10n.entryTagUnknown
        : (tag.isGone
              ? l10n.entryDeletedMark(tag.name)
              : tag.isPending
              ? l10n.entryTagNewMark(tag.name)
              : tag.name);
    return Chip(
      avatar: ColorDot(parseHexColor(tag?.color)),
      label: Text(label),
      visualDensity: VisualDensity.compact,
    );
  }

  /// The accounts row [index] of an account split may take: none chosen in
  /// another row and, after the first row, only accounts in the first row's
  /// currency (the parts add up to one total).
  List<Account> _accountChoices(List<Account> usable, int index) {
    final split = _accountSplit!;
    final taken = {
      for (var i = 0; i < split.rows.length; i++)
        if (i != index && split.rows[i].choiceId != null)
          split.rows[i].choiceId!,
    };
    final first = [
      for (final a in usable)
        if (a.id == split.firstChoice) a,
    ].firstOrNull;
    return [
      for (final a in usable)
        if (!taken.contains(a.id) &&
            (index == 0 || first == null || a.currency == first.currency))
          a,
    ];
  }

  /// The account field of a row of the account split (issue #69).
  Widget _accountSplitField(
    AccountsController accounts,
    List<Account> usable,
    int index,
  ) {
    final l10n = AppLocalizations.of(context);
    final split = _accountSplit!;
    final choices = _accountChoices(usable, index);
    final chosen = split.rows[index].choiceId;
    final value = choices.any((a) => a.id == chosen) ? chosen : null;
    return DropdownButtonFormField<String>(
      key: ValueKey('split-account-$index-$value'),
      initialValue: value,
      isExpanded: true,
      decoration: InputDecoration(
        isDense: true,
        labelText: l10n.entryAccountLabel,
        errorText: _triedToSave && value == null ? '' : null,
        errorStyle: const TextStyle(height: 0, fontSize: 0),
      ),
      items: [
        for (final a in choices)
          DropdownMenuItem(
            value: a.id,
            child: Text(a.name, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: _saving
          ? null
          : (id) => setState(() {
              if (index == 0) {
                final before = _currency();
                _accountId = id;
                _fillDraftAmount(accounts, id);
                split.rows[0].choiceId = id;
                // Other rows must share the first account's currency.
                final currency = accounts.accountById(id ?? '')?.currency;
                for (final row in split.rows.skip(1)) {
                  final other = accounts.accountById(row.choiceId ?? '');
                  if (other != null && other.currency != currency) {
                    row.choiceId = null;
                  }
                }
                // Amounts typed for the old currency may not fit the new
                // one (`12,50` in yen): those rows ask for an amount again.
                final after = _currency();
                if (after != before) {
                  split.clearAmountsInvalidIn(after);
                } else {
                  split.recompute();
                }
              } else {
                split.setChoice(index, id);
              }
            }),
    );
  }

  /// Takes out of the account split every account that can no longer be used:
  /// gone, not added any more, in another currency than the first row's (rows
  /// after the first), or chosen twice.
  void _dropUnusableSplitAccounts(List<Account> usable) {
    final split = _accountSplit;
    if (split == null) return;
    Account? byId(String? id) => [
      for (final a in usable)
        if (a.id == id) a,
    ].firstOrNull;
    final first = byId(split.firstChoice);
    final changed = split.clearChoices((index, id) {
      final a = byId(id);
      if (a == null) return false;
      return index == 0 || first == null || a.currency == first.currency;
    });
    if (changed) setState(() {});
  }

  /// The usable accounts that could join [first] in a split by account.
  static bool _canSplitAccounts(List<Account> usable, Account first) =>
      usable.any((a) => a.id != first.id && a.currency == first.currency);

  /// Look-alike merchants for a name read from a notification, and the original
  /// name as one more choice (issue #60). The user always sees what the
  /// notification said and can go back to it with one tap.
  Widget _merchantSuggestionBox(
    AppLocalizations l10n,
    LookupsController lookups,
    _MerchantSuggestion suggestion,
  ) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.entryMerchantSuggestion(suggestion.original),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final id in suggestion.merchantIds)
                if (lookups.merchantById(id) case final m?)
                  ChoiceChip(
                    label: Text(m.name),
                    selected: _merchantId == id,
                    onSelected: _saving
                        ? null
                        : (_) => setState(() {
                            _merchantId = id;
                            _newMerchantName = null;
                          }),
                  ),
              ChoiceChip(
                label: Text(l10n.entryMerchantUseOriginal(suggestion.original)),
                selected: _newMerchantName == suggestion.original,
                onSelected: _saving
                    ? null
                    : (_) => setState(() {
                        _merchantId = null;
                        _newMerchantName = suggestion.original;
                      }),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Issue #95: what the newest similar entry on the phone offers to a draft
  /// made from a notification, limited to the fields that are still empty (it
  /// never replaces what the draft or the user chose). Null when there is
  /// nothing to offer.
  SimilarEntryProposal? _similarProposal(
    EntriesController entries,
    LookupsController lookups,
  ) {
    final draft = _draft;
    if (draft == null || !draft.fromNotification) return null;
    if (_similarDismissed || _saving || _isTransfer) return null;
    final wantCategory = _categoryId == null && _split == null;
    final wantNote = _note.text.trim().isEmpty;
    final wantTags = _tagIds.isEmpty;
    if (!wantCategory && !wantNote && !wantTags) return null;
    final found = similarEntryProposal(
      [...entries.history, ...entries.notSynced],
      type: _type,
      merchantId: _merchantId,
      newMerchantName: _newMerchantName,
      amountCents: draft.content.amountCents,
      currency: draft.content.currency,
      knownCategory: (id) => entries.categories.any((c) => c.id == id),
      knownTag: (id) => lookups.tags.any((t) => t.id == id),
      categoryName: (id) => entries.categoryById(id)?.name,
      merchantName: (e) =>
          lookups.merchantById(e.merchantId)?.name ?? e.newMerchantName,
    );
    if (found == null) return null;
    final offer = SimilarEntryProposal(
      date: found.date,
      categoryId: wantCategory ? found.categoryId : null,
      note: wantNote ? found.note : null,
      tagIds: wantTags ? found.tagIds : const [],
    );
    return offer.isEmpty ? null : offer;
  }

  /// "Like your entry of …": the earlier entry's category, note and tags, one
  /// tap to use them, one to close the box (issue #95).
  Widget _similarEntryBox(
    AppLocalizations l10n,
    EntriesController entries,
    LookupsController lookups,
    SimilarEntryProposal proposal,
  ) {
    final date = parseIsoDate(proposal.date);
    final parts = <String>[
      if (proposal.categoryId case final id?)
        entries.categoryById(id)?.label ?? '',
      if (proposal.note case final note?) '\u201c$note\u201d',
      for (final id in proposal.tagIds) lookups.tagById(id)?.name ?? '',
    ]..removeWhere((p) => p.isEmpty);
    return Padding(
      key: const ValueKey('similar-entry'),
      padding: const EdgeInsets.only(top: 8),
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 4, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.entrySimilarTitle(
                  date == null
                      ? proposal.date
                      : formatSureDate(date, entries.dateFormat),
                ),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 4),
              Text(parts.join(' \u00b7 ')),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => setState(() => _similarDismissed = true),
                    child: Text(l10n.entrySimilarDismiss),
                  ),
                  TextButton(
                    onPressed: () => setState(() {
                      if (proposal.categoryId case final id?) _categoryId = id;
                      if (proposal.note case final note?) _note.text = note;
                      if (proposal.tagIds.isNotEmpty) {
                        _tagIds = {...proposal.tagIds};
                      }
                    }),
                    child: Text(l10n.entrySimilarUse),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The name shown for the chosen merchant, or null for none.
  String? _merchantLabel(AppLocalizations l10n, LookupsController lookups) {
    final typed = _newMerchantName;
    if (typed != null) return l10n.entryMerchantNewMark(typed);
    final id = _merchantId;
    if (id == null) return null;
    final known = lookups.merchantById(id);
    if (known == null) return l10n.entryMerchantUnknown;
    return known.isGone ? l10n.entryDeletedMark(known.name) : known.name;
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
    if (!_triedToSave && !_triedDraft) return null;
    final currency = account?.currency ?? 'EUR';
    final parsed = parseAmount(_amount.text, currency);
    final problem = parsed.problem;
    return problem == null ? null : amountProblemText(l10n, problem, currency);
  }

  Future<void> _save(
    EntriesController entries,
    Account? account,
    List<Account> usable,
  ) async {
    setState(() {
      _triedToSave = true;
      _saveFailed = false;
    });
    if (_isTransfer) return _saveTransfer(entries, account, usable);
    // A split is checked first: its rows must add up to the total exactly (the
    // red text under the rows says what is missing).
    final split = _split;
    final splitLines = split?.lines();
    if (split != null && splitLines == null) return;
    // The same for a split by account: the parts must add up to the total. A
    // row whose account is gone by now (or repeats another row's) asks for an
    // account again, so the red text says what is missing.
    if (_accountSplitting) _dropUnusableSplitAccounts(usable);
    final accountParts = _accountSplitting ? _accountSplit!.parts() : null;
    if (_accountSplitting && accountParts == null) return;
    if (accountParts != null &&
        {for (final (id, _) in accountParts) id}.length !=
            accountParts.length) {
      return;
    }
    final category = [
      for (final c in entries.categories)
        if (c.id == (split == null ? _categoryId : split.firstChoice)) c,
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
    final lookups = context.read<LookupsController>();
    final merchantName =
        _newMerchantName ?? lookups.merchantById(_merchantId)?.name;
    final note = _editing && _note.text.trim() == _initialAutoName
        ? ''
        : _note.text;
    final name = resolveEntryName(
      note: note,
      merchantName: merchantName,
      categoryName: splitLines == null
          ? category.name
          : _splitName(entries, splitLines),
    )!;
    final draft = EntryDraft(
      type: _type,
      accountId: account.id,
      currency: account.currency,
      amountCents: parsed.cents!,
      date: isoDate(_date),
      categoryId: category.id,
      name: name,
      merchantId: _merchantId,
      newMerchantName: _newMerchantName,
      tagIds: [..._tagIds],
      splits: splitLines,
      // Only a note the user wrote is remembered for the suggestions.
      typedNote:
          isRememberableNote(
            note,
            categoryName: splitLines == null
                ? category.name
                : _splitName(entries, splitLines),
            merchantName: merchantName,
          )
          ? note.trim()
          : null,
    );

    // Issue #58/#69: a split by account makes one entry per row, all in one
    // database write. The note for the suggestions is remembered once.
    if (accountParts != null) {
      final parts = <EntryDraft>[];
      for (final (accountId, cents) in accountParts) {
        final partAccount = [
          for (final a in usable)
            if (a.id == accountId) a,
        ].firstOrNull;
        if (partAccount == null) return;
        parts.add(
          EntryDraft(
            type: _type,
            accountId: partAccount.id,
            currency: partAccount.currency,
            amountCents: cents,
            date: draft.date,
            categoryId: category.id,
            name: name,
            merchantId: _merchantId,
            newMerchantName: _newMerchantName,
            tagIds: [..._tagIds],
            typedNote: parts.isEmpty ? draft.typedNote : null,
          ),
        );
      }
      await _commit(l10n, messenger, navigator, () async {
        return (await entries.saveSplit(
          parts,
          removeDraftId: _draft?.id,
        )).sending;
      });
      return;
    }

    // Nothing changed: nothing to save, nothing to send.
    if (original != null &&
        !widget.fromServerVersion &&
        original.syncState != SyncState.needsAttention &&
        draft.type == original.type &&
        draft.accountId == original.accountId &&
        draft.amountCents == original.amountCents &&
        draft.date == original.date &&
        draft.categoryId == original.categoryId &&
        draft.merchantId == original.merchantId &&
        draft.newMerchantName == original.newMerchantName &&
        Entry.sameTags(draft.tagIds, original.tagIds) &&
        draft.name == original.name &&
        _sameSplit(draft.splits, original.splitLines)) {
      navigator.pop();
      return;
    }

    await _commit(l10n, messenger, navigator, () async {
      if (_editing) {
        final result = await entries.saveEdit(widget.editLocalId!, draft);
        return result.saved ? result.sending : null;
      }
      return (await entries.save(draft, removeDraftId: _draft?.id)).sending;
    });
  }

  static bool _sameSplit(List<SplitLine>? a, List<SplitLine>? b) =>
      a == null || b == null ? a == b : SplitLines.sameParts(a, b);

  /// A transfer: two entries from one form (M7).
  Future<void> _saveTransfer(
    EntriesController entries,
    Account? from,
    List<Account> usable,
  ) async {
    if (from == null) return;
    final to = _selectedTarget(_targets(usable, from));
    final parsed = parseAmount(_amount.text, from.currency);
    if (parsed.cents == null || to == null) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final names = transferHalfNames(
      note: _note.text,
      fromName: from.name,
      toName: to.name,
    );
    final note = _note.text.trim();
    final draft = TransferDraft(
      fromAccountId: from.id,
      toAccountId: to.id,
      currency: from.currency,
      amountCents: parsed.cents!,
      date: isoDate(_date),
      outName: names.out,
      inName: names.into,
      typedNote: note.isEmpty ? null : note,
    );
    final transfer = _transfer;
    // Nothing changed: nothing to save, nothing to send.
    if (transfer != null &&
        !widget.fromServerVersion &&
        !transfer.needsAttention &&
        transfer.out!.accountId == draft.fromAccountId &&
        transfer.into!.accountId == draft.toAccountId &&
        transfer.amountCents == draft.amountCents &&
        transfer.date == draft.date &&
        // The note, not the names: the default names follow the accounts' names,
        // which the server may have changed since the transfer was made.
        (draft.typedNote ?? '') ==
            (transfer.typedNote(fromName: from.name, toName: to.name) ?? '')) {
      navigator.pop();
      return;
    }
    await _commit(l10n, messenger, navigator, () async {
      if (transfer != null) {
        final result = await entries.saveTransferEdit(transfer.groupId, draft);
        return result.saved ? result.sending : null;
      }
      return (await entries.saveTransfer(
        draft,
        removeDraftId: _draft?.id,
      )).sending;
    });
  }

  /// Writes to the phone's database; only then says "Saved", closes the form
  /// and shows how the send went. [write] returns the send (or null when the
  /// entry cannot be changed any more).
  Future<void> _commit(
    AppLocalizations l10n,
    ScaffoldMessengerState messenger,
    NavigatorState navigator,
    Future<Future<SendReport>?> Function() write,
  ) async {
    final login = context.read<ConnectionController>().usesLogin;
    setState(() => _saving = true);
    final Future<SendReport> sending;
    try {
      final started = await write();
      if (started == null) {
        if (mounted) {
          setState(() => _saving = false);
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(l10n.entryNotEditable)));
        }
        return;
      }
      sending = started;
    } catch (e, s) {
      // Not in the database: do NOT say "Saved". The form stays as it is.
      SafeLogger.instance.log(LogEvent.uiError, error: e, stack: s);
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
          content: Text(sendReportText(l10n, report, login: login)),
          duration: Duration(seconds: report.isSent ? 4 : 10),
          showCloseIcon: !report.isSent,
        ),
      );
  }

  /// Keeps what is in the form as a draft on this phone (decision Q25).
  /// Nothing is required; a typed amount must be a valid one.
  Future<void> _saveAsDraft(Account? account, List<Account> usable) async {
    setState(() {
      _triedDraft = true;
      _saveFailed = false;
    });
    int? cents;
    String? currency;
    if (_amount.text.trim().isNotEmpty) {
      if (account == null) return;
      final parsed = parseAmount(_amount.text, account.currency);
      if (parsed.cents == null) return;
      cents = parsed.cents;
      currency = account.currency;
    } else if (_draftMoney != null) {
      // Not typed over: the draft keeps the amount it had.
      cents = _draftMoney!.cents;
      currency = _draftMoney!.currency;
    }
    final target = _isTransfer && account != null
        ? _selectedTarget(_targets(usable, account))
        : null;
    // Issue #69: an unfinished split (by account or by category) is kept as
    // it is (the parts need not add up yet), but a typed part must be a valid
    // amount. The amounts are in the chosen account's currency.
    List<DraftSplitPart>? draftParts(SplitEditor? split) {
      if (split == null) return null;
      final partCurrency = account?.currency;
      return [
        for (final (id, partCents) in split.draftParts())
          DraftSplitPart(
            id: id,
            amountCents: partCurrency == null ? null : partCents,
            currency: partCents == null || partCurrency == null
                ? null
                : partCurrency,
          ),
      ];
    }

    final accountRows = _accountSplitting ? _accountSplit : null;
    final categoryRows = _isTransfer ? null : _split;
    if (accountRows?.hasInvalidAmount == true ||
        categoryRows?.hasInvalidAmount == true) {
      return;
    }
    final accountSplit = draftParts(accountRows);
    final categorySplit = draftParts(categoryRows);
    final note = _note.text.trim();
    final content = DraftContent(
      type: _type,
      date: isoDate(_date),
      accountId: account?.id,
      toAccountId: target?.id,
      amountCents: cents,
      currency: currency,
      categoryId: _isTransfer
          ? null
          : (categoryRows == null ? _categoryId : categoryRows.firstChoice),
      merchantId: _isTransfer ? null : _merchantId,
      newMerchantName: _isTransfer ? null : _newMerchantName,
      note: note.isEmpty ? null : note,
      tagIds: _isTransfer ? const [] : [..._tagIds],
      accountSplit: accountSplit,
      categorySplit: categorySplit,
    );
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final drafts = context.read<DraftsController>();
    setState(() => _saving = true);
    try {
      final existing = _draft;
      // A draft deleted meanwhile is made again rather than lost.
      if (existing == null || !await drafts.update(existing.id, content)) {
        await drafts.create(content);
      }
    } catch (e, s) {
      SafeLogger.instance.log(LogEvent.uiError, error: e, stack: s);
      if (mounted) {
        setState(() => _saving = false);
        messenger
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.entryDraftSaveError)));
      }
      return;
    }
    SafeLogger.instance.log(LogEvent.draftSaved, count: 1);
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.entryDraftSaved)));
  }

  Future<void> _deleteDraft() async {
    final draft = _draft;
    if (draft == null) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await confirmDestructive(
      context,
      title: l10n.draftDeleteConfirmTitle,
      body: l10n.draftDeleteConfirmBody,
      action: l10n.draftDelete,
    );
    if (!confirmed || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await context.read<DraftsController>().delete(draft.id);
    SafeLogger.instance.log(LogEvent.draftDeleted, count: 1);
    navigator.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.draftDeleted)));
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

  /// Everything the user can change here, for [LeaveGuard].
  String _formState() {
    String rows(SplitEditor? split) => split == null
        ? ''
        : [for (final r in split.rows) (r.choiceId, r.amount.text)].join();
    return [
      _type.name,
      _amount.text,
      _accountId,
      _toAccountId,
      _categoryId,
      _merchantId,
      _newMerchantName,
      (_tagIds.toList()..sort()).join(','),
      _date.toIso8601String(),
      rows(_split),
      rows(_accountSplit),
      _note.text,
    ].join('\n');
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
    // The calendar day before, not 24 hours before: on the day after a
    // daylight-saving change those differ (review of issue #86).
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final category = [
      for (final c in entries.categories)
        if (c.id == _categoryId) c,
    ].firstOrNull;
    final scheme = Theme.of(context).colorScheme;
    final lookups = context.watch<LookupsController>();
    final suggestions = lookups.noteSuggestions(_note.text);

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
                  PaneRoute<void>(
                    panes: PaneScope.maybeOf(context)?.controller,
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
              Text(
                _oneHalf ? l10n.entryTransferOneHalfTitle : l10n.entryGoneTitle,
                style: textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                _oneHalf ? l10n.entryTransferOneHalfBody : l10n.entryGoneBody,
              ),
            ],
          ),
        ),
      );
    }

    final currency = account!.currency;
    final money = accounts.money;
    final targets = _isTransfer ? _targets(usable, account) : <Account>[];
    final target = _isTransfer ? _selectedTarget(targets) : null;
    return LeaveGuard(
      saving: _saving,
      fields: [_amount, _note],
      current: _formState,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            _editing
                ? (_isTransfer
                      ? l10n.entryTransferEditTitle
                      : l10n.entryEditTitle)
                : (_draft != null ? l10n.entryDraftTitle : l10n.entryTitle),
          ),
          actions: [
            if (_draft != null)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: l10n.draftDelete,
                onPressed: _saving ? null : _deleteDraft,
              ),
            if (_editing && _original != null)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                tooltip: l10n.entryDelete,
                onPressed: _saving ? null : _delete,
              ),
          ],
        ),
        body: SafeArea(
          child: WithBottomActions(
            // Save is pinned under the form, above the keyboard (issue #87, U8).
            actions: BottomActions(
              // In the pinned bar, so it is seen wherever the form is scrolled.
              message: _saveFailed
                  ? Text(
                      l10n.entrySaveError,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.error,
                      ),
                    )
                  : null,
              primary: FilledButton(
                onPressed: _saving
                    ? null
                    : () => _save(entries, account, usable),
                child: Text(_saving ? l10n.entrySaving : l10n.entrySave),
              ),
              // Decision Q25: a quiet second way out, next to the real one.
              // A split (by account or by category) can be kept as a draft too
              // (issue #69), also while its parts do not add up yet.
              secondary: _editing
                  ? null
                  : TextButton(
                      onPressed: _saving
                          ? null
                          : () => _saveAsDraft(account, usable),
                      child: Text(l10n.entrySaveAsDraft),
                    ),
            ),
            content: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (widget.fromServerVersion)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(l10n.entryFromServerNote),
                  ),
                // A transfer cannot become an expense or an income (or the other way
                // round): they are different things in Sure.
                if (!(_editing && _isTransfer)) ...[
                  TypeTabs(
                    withTransfer: !_editing,
                    selected: _type,
                    onChanged: _saving
                        ? null
                        : (value) => setState(() {
                            _type = value;
                            // A transfer has no category, so no split either.
                            if (_type.isTransfer && _split != null) {
                              _categoryId = _split!.firstChoice ?? _categoryId;
                              _split!.dispose();
                              _split = null;
                            }
                            // Nor a split by account (it has its own two accounts).
                            if (_type.isTransfer) _dropAccountSplit();
                          }),
                  ),
                  const SizedBox(height: 16),
                ],
                TextField(
                  controller: _amount,
                  focusNode: _amountFocus,
                  // Issue #99: a draft is mostly filled already and finished by
                  // picking from lists, so it opens without the keyboard.
                  autofocus: _draft == null,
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
                    labelText: _accountSplitting
                        ? l10n.entryAccountSplitTotal
                        : l10n.entryAmountLabel,
                    suffixText: money.symbolFor(currency),
                    // "0,00" in the user's number format, so the empty field
                    // says what it wants (issue #87, U18).
                    hintText: money.editable(Money(0, currency)),
                    // Muted, so it is never mistaken for a typed amount.
                    hintStyle: textTheme.headlineMedium?.copyWith(
                      color: scheme.onSurfaceVariant.withValues(alpha: 0.6),
                    ),
                    errorText: _amountError(l10n, account),
                    errorMaxLines: 3,
                    helperText:
                        _draftMoney != null &&
                            _draftMoney!.currency != currency &&
                            _amount.text.trim().isEmpty
                        ? l10n.entryDraftAmountOtherCurrency(
                            money.format(_draftMoney!),
                          )
                        : null,
                    helperMaxLines: 3,
                  ),
                ),
                const SizedBox(height: 16),
                // Issue #69: split by account, rows like the split by category.
                if (_accountSplitting)
                  SplitRows(
                    key: const ValueKey('account-split-rows'),
                    editor: _accountSplit!,
                    choiceField: (context, i) =>
                        _accountSplitField(accounts, usable, i),
                    needChoicesText: l10n.entryAccountSplitNeedAccounts,
                    currencySymbol: money.symbolFor(currency),
                    enabled: !_saving,
                    showErrors: _triedToSave,
                    markBadAmounts: _triedDraft,
                    // Never more rows than accounts that could fill them.
                    canAdd:
                        usable.where((a) => a.currency == currency).length >
                        _accountSplit!.rows.length,
                    onRemove: _removeAccountSplitRow,
                    formatMoney: (cents) =>
                        money.format(Money(cents, currency)),
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: account.id,
                        key: ValueKey('account-${account.id}'),
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: _isTransfer
                              ? l10n.entryTransferFromLabel
                              : l10n.entryAccountLabel,
                        ),
                        items: [
                          for (final a in usable)
                            DropdownMenuItem(
                              value: a.id,
                              child: Text(
                                a.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: _saving
                            ? null
                            : (value) => setState(() {
                                _accountId = value;
                                _fillDraftAmount(accounts, value);
                                _split?.recompute();
                              }),
                      ),
                      // A labelled button under the field, so the field keeps the
                      // full width and the button says what it does (issue #87,
                      // U19; was a small icon next to the field).
                      if (!_editing &&
                          !_isTransfer &&
                          _canSplitAccounts(usable, account))
                        TextButton.icon(
                          key: const ValueKey('account-split-button'),
                          icon: const Icon(Icons.call_split),
                          label: Text(l10n.entryAccountSplitAdd),
                          // Not together with a split by category.
                          onPressed: _saving || _split != null
                              ? null
                              : () => _startAccountSplit(account.id),
                        ),
                    ],
                  ),
                if (!_editing &&
                    !_isTransfer &&
                    _split != null &&
                    _canSplitAccounts(usable, account))
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      l10n.entryAccountSplitBlocked,
                      style: textTheme.bodySmall,
                    ),
                  ),
                if (_accountSplitting)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      l10n.entryAccountSplitNote,
                      style: textTheme.bodySmall,
                    ),
                  ),
                if (_isTransfer) ...[
                  const SizedBox(height: 16),
                  if (targets.isEmpty)
                    Text(l10n.entryTransferNoTarget)
                  else
                    DropdownButtonFormField<String>(
                      initialValue: target?.id,
                      key: ValueKey('to-account-${account.id}-${target?.id}'),
                      isExpanded: true,
                      hint: Text(l10n.entryTransferToChoose),
                      decoration: InputDecoration(
                        labelText: l10n.entryTransferToLabel,
                        errorText: _triedToSave && target == null
                            ? l10n.entryTransferToRequired
                            : null,
                      ),
                      items: [
                        for (final a in targets)
                          DropdownMenuItem(
                            value: a.id,
                            child: Text(
                              a.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: _saving
                          ? null
                          : (value) => setState(() => _toAccountId = value),
                    ),
                  // A short line; the full explanation behind the ⓘ (issue
                  // #87, U20). A change to a transfer keeps its own short note.
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: _editing
                        ? Text(
                            l10n.entryTransferEditNote,
                            style: textTheme.bodySmall,
                          )
                        : Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.entryTransferShort,
                                  style: textTheme.bodySmall,
                                ),
                              ),
                              InfoButton(
                                title: l10n.entryTypeTransfer,
                                text: l10n.entryTransferNote,
                              ),
                            ],
                          ),
                  ),
                ] else if (_original?.serverId != null &&
                    account.id != _original!.accountId)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(l10n.entryMoveNote, style: textTheme.bodySmall),
                  ),
                const SizedBox(height: 16),
                if (_isTransfer)
                  const SizedBox.shrink()
                else if (entries.categories.isEmpty)
                  _NoCategories(
                    title: l10n.entryNoCategoriesTitle,
                    body: l10n.entryNoCategoriesBody,
                  )
                else if (_split != null)
                  SplitRows(
                    editor: _split!,
                    choiceField: (context, i) => SplitCategoryField(
                      index: i,
                      categoryId: _split!.rows[i].choiceId,
                      categories: entries.categories,
                      enabled: !_saving,
                      showErrors: _triedToSave,
                      onPick: () => _pickSplitCategory(i),
                    ),
                    needChoicesText: l10n.entrySplitNeedCategories,
                    currencySymbol: money.symbolFor(currency),
                    enabled: !_saving,
                    showErrors: _triedToSave,
                    markBadAmounts: _triedDraft,
                    onRemove: _removeSplitRow,
                    formatMoney: (cents) =>
                        money.format(Money(cents, currency)),
                  )
                else
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkWell(
                        onTap: _saving ? null : _pickCategory,
                        child: InputDecorator(
                          decoration: InputDecoration(
                            labelText: l10n.entryCategoryLabel,
                            suffixIcon: const Icon(Icons.arrow_drop_down),
                            errorText: _triedToSave && category == null
                                ? l10n.entryCategoryRequired
                                : null,
                            // Issue #18: what is left of this category's budget.
                            helperText: _budgetText(
                              context,
                              entries,
                              account,
                              category,
                            ),
                            helperMaxLines: 3,
                          ),
                          child: Row(
                            children: [
                              if (category != null) ...[
                                CategoryAvatar(category, size: 24),
                                const SizedBox(width: 12),
                              ],
                              Expanded(
                                child: Text(
                                  category?.label ?? l10n.entryCategoryChoose,
                                  style: category == null
                                      ? textTheme.bodyLarge?.copyWith(
                                          color: scheme.onSurfaceVariant,
                                        )
                                      : textTheme.bodyLarge,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Under the field, labelled (issue #87, U19). It used to be
                      // the owner's small icon button next to the field.
                      if (!_editing || _original?.isReadOnly != true)
                        TextButton.icon(
                          key: const ValueKey('split-button'),
                          icon: const Icon(Icons.call_split),
                          label: Text(l10n.entrySplitButton),
                          onPressed:
                              _saving ||
                                  entries.categories.isEmpty ||
                                  _accountSplitting
                              ? null
                              : _startSplit,
                        ),
                    ],
                  ),
                // Issue #36: the most used categories, one tap each (new entries).
                if (!_editing &&
                    !_isTransfer &&
                    !_saving &&
                    _split == null &&
                    entries.categories.isNotEmpty)
                  _QuickCategories(
                    categories: mostUsedCategories(
                      entries.categories,
                      lookups.categoryUsage,
                    ),
                    selectedId: _categoryId,
                    label: l10n.entryQuickCategories,
                    onPick: (id) => setState(() => _categoryId = id),
                  ),
                const SizedBox(height: 16),
                SectionHeading(l10n.entryDateLabel),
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
                    // A chip like the two before it, highlighted only for a date
                    // picked in the calendar (issue #86, U21): one choice is
                    // highlighted at a time.
                    ChoiceChip(
                      avatar: const Icon(Icons.calendar_today, size: 18),
                      label: Text(formatSureDate(_date, entries.dateFormat)),
                      selected: _date != today && _date != yesterday,
                      showCheckmark: false,
                      onSelected: _saving ? null : (_) => _pickDate(),
                    ),
                  ],
                ),
                if (!_isTransfer) ...[
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: _saving ? null : _pickMerchant,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: l10n.entryMerchantLabel,
                        suffixIcon: const Icon(Icons.arrow_drop_down),
                      ),
                      child: Text(
                        _merchantLabel(l10n, lookups) ??
                            l10n.entryMerchantChoose,
                        style: _merchantLabel(l10n, lookups) == null
                            ? textTheme.bodyLarge?.copyWith(
                                color: scheme.onSurfaceVariant,
                              )
                            : textTheme.bodyLarge,
                      ),
                    ),
                  ),
                  if (_suggestion case final suggestion?)
                    _merchantSuggestionBox(l10n, lookups, suggestion),
                  if (_similarProposal(entries, lookups) case final proposal?)
                    _similarEntryBox(l10n, entries, lookups, proposal),
                ],
                const SizedBox(height: 16),
                TextField(
                  controller: _note,
                  enabled: !_saving,
                  textCapitalization: TextCapitalization.sentences,
                  inputFormatters: [LengthLimitingTextInputFormatter(200)],
                  decoration: InputDecoration(
                    labelText: l10n.entryNoteLabel,
                    helperText: _isTransfer
                        ? l10n.entryNoteHelperTransfer
                        : l10n.entryNoteHelper,
                    helperMaxLines: 2,
                  ),
                ),
                if (suggestions.isNotEmpty && !_saving)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Semantics(
                      container: true,
                      label: l10n.entryNoteSuggestions,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final text in suggestions)
                            ActionChip(
                              avatar: const Icon(Icons.history, size: 18),
                              label: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 260,
                                ),
                                child: Text(
                                  text,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              onPressed: () => setState(() {
                                _note.value = TextEditingValue(
                                  text: text,
                                  selection: TextSelection.collapsed(
                                    offset: text.length,
                                  ),
                                );
                              }),
                            ),
                        ],
                      ),
                    ),
                  ),
                if (!_isTransfer) ...[
                  const SizedBox(height: 16),
                  InkWell(
                    onTap: _saving ? null : _pickTags,
                    child: InputDecorator(
                      decoration: InputDecoration(
                        labelText: l10n.entryTagsLabel,
                        suffixIcon: const Icon(Icons.arrow_drop_down),
                      ),
                      child: _tagIds.isEmpty
                          ? Text(
                              l10n.entryTagsChoose,
                              style: textTheme.bodyLarge?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            )
                          : Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                for (final id in _tagIds)
                                  _tagChip(l10n, lookups, id),
                              ],
                            ),
                    ),
                  ),
                ],
                if (_draft?.sourceText case final source?) ...[
                  const SizedBox(height: 16),
                  _DraftSource(
                    title: l10n.entryDraftSourceTitle,
                    text: source,
                    note: l10n.entryDraftSourceNote,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Chips for the most used categories, at most two lines: as many as fit.
class _QuickCategories extends StatelessWidget {
  const _QuickCategories({
    required this.categories,
    required this.selectedId,
    required this.label,
    required this.onPick,
  });

  final List<EntryCategory> categories;
  final String? selectedId;
  final String label;
  final ValueChanged<String> onPick;

  static const _spacing = 8.0;
  static const _maxLines = 2;

  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const SizedBox.shrink();
    final style = Theme.of(context).textTheme.labelLarge;
    final scale = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final available = constraints.maxWidth;
        // A chip: the name plus the chip's own padding (plus a little spare, so
        // a line never wraps by mistake).
        final widths = <double>[
          for (final c in categories)
            (TextPainter(
                  text: TextSpan(text: c.name, style: style),
                  textDirection: Directionality.of(context),
                  textScaler: scale,
                  maxLines: 1,
                )..layout()).width +
                40,
        ];
        final count = chipsThatFit(
          widths,
          available: available,
          spacing: _spacing,
          maxLines: _maxLines,
        );
        if (count == 0) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Semantics(
            container: true,
            label: label,
            child: Wrap(
              spacing: _spacing,
              runSpacing: _spacing,
              children: [
                for (final c in categories.take(count))
                  _chip(context, c, available),
              ],
            ),
          ),
        );
      },
    );
  }

  /// A chip in the category's own colour: tinted when not picked, solid when
  /// picked, with the category's icon in front (as in the category list).
  Widget _chip(BuildContext context, EntryCategory c, double available) {
    final scheme = Theme.of(context).colorScheme;
    final color = parseHexColor(c.color);
    final picked = c.id == selectedId;
    return ChoiceChip(
      avatar: CategoryAvatar(c, size: 20),
      label: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: available - 68),
        child: Text(
          c.name,
          overflow: TextOverflow.ellipsis,
          semanticsLabel: c.label,
        ),
      ),
      selected: picked,
      showCheckmark: false,
      backgroundColor: color == null
          ? null
          : Color.alphaBlend(color.withAlpha(48), scheme.surface),
      selectedColor: color,
      side: color == null ? null : BorderSide(color: color),
      labelStyle: picked && color != null
          ? TextStyle(color: onColor(color), fontWeight: FontWeight.w600)
          : null,
      onSelected: (_) => onPick(c.id),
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

/// The notification a draft was made from, so the user can check what was
/// read (decision Q25). Never sent anywhere.
class _DraftSource extends StatelessWidget {
  const _DraftSource({
    required this.title,
    required this.text,
    required this.note,
  });

  final String title;
  final String text;
  final String note;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: textTheme.titleSmall),
            const SizedBox(height: 8),
            SelectableText(text, style: textTheme.bodyMedium),
            const SizedBox(height: 8),
            Text(
              note,
              style: textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The look-alike merchants offered for a notification's merchant name.
class _MerchantSuggestion {
  const _MerchantSuggestion(this.original, this.merchantIds);

  /// What the notification said.
  final String original;

  /// Ids of the look-alikes, the closest first.
  final List<String> merchantIds;
}

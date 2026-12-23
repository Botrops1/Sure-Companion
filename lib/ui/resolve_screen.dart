import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/account.dart';
import '../domain/date_period.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/server_version.dart';
import '../domain/sure_date_format.dart';
import '../domain/transfer.dart';
import '../l10n/app_localizations.dart';
import '../state/accounts_controller.dart';
import '../state/entries_controller.dart';
import '../state/lookups_controller.dart';
import 'category_picker_screen.dart';
import 'entry_details.dart';
import 'entry_form_screen.dart';
import 'l10n_text.dart';
import 'merchant_picker_screen.dart';
import 'panes.dart';
import 'widgets/destructive.dart';

/// Plan 13, screen 9: an entry that needs a decision (plan 7 and 6.2 step 3).
/// Nothing is sent and nothing is deleted until the user chooses, and the
/// screen says in plain words what each choice does.
///
/// It handles:
/// - the entry was changed in the web app and on the phone (both versions side
///   by side; keep the phone's, keep the server's, or edit),
/// - Sure holds other values than the phone (same screen),
/// - the entry was deleted in the web app but changed on the phone (re-create
///   or discard),
/// - the user deleted it but it was changed in the web app (delete anyway or
///   keep it),
/// - the account or the category was deleted on the server (pick another),
/// - a tag was deleted on the server (remove it), or the merchant was deleted
///   or not accepted (pick another, or send without).
class ResolveScreen extends StatefulWidget {
  const ResolveScreen({super.key, required this.localId});

  final String localId;

  @override
  State<ResolveScreen> createState() => _ResolveScreenState();
}

class _ResolveScreenState extends State<ResolveScreen> {
  bool _busy = false;
  bool _closing = false;
  String? _pickedAccountId;
  String? _pickedCategoryId;
  String? _pickedMerchantId;

  void _close(String? message) {
    if (_closing) return;
    _closing = true;
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    if (message != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  /// Runs one of the user's choices; the screen closes when it worked.
  Future<void> _run(Future<bool> Function() action, String message) async {
    setState(() => _busy = true);
    final done = await action();
    if (!mounted) return;
    if (done) {
      _close(message);
    } else {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final entries = context.watch<EntriesController>();
    final entry = entries.findEntry(widget.localId);

    // Decided (or gone): nothing left to decide on this screen.
    if (entry == null ||
        !(entry.needsAttention && EntryError.needsResolving(entry.lastError))) {
      if (!_closing) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _close(null);
        });
      }
      return Scaffold(
        appBar: AppBar(title: Text(l10n.resolveTitle)),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(l10n.resolveGone),
        ),
      );
    }

    final code = entry.lastError;
    final String title;
    final String body;
    final List<Widget> actions;
    var showVersions = false;
    switch (code) {
      case EntryError.conflict:
      case EntryError.differsFromServer:
        title = code == EntryError.conflict
            ? l10n.resolveConflictTitle
            : l10n.resolveDiffersTitle;
        body = code == EntryError.conflict
            ? l10n.resolveConflictBody
            : l10n.resolveDiffersBody;
        showVersions = entry.serverVersion != null;
        actions = _conflictActions(l10n, entries, entry);
      case EntryError.goneOnServer:
        title = l10n.resolveGoneTitle;
        body = l10n.resolveGoneBody;
        showVersions = false;
        actions = _goneActions(l10n, entries, entry);
      case EntryError.deleteConflict:
        title = l10n.resolveDeleteConflictTitle;
        body = l10n.resolveDeleteConflictBody;
        showVersions = entry.serverVersion != null;
        actions = _deleteConflictActions(l10n, entries, entry);
      case EntryError.accountGone:
        title = l10n.resolveAccountGoneTitle;
        body = l10n.resolveAccountGoneBody;
        actions = _accountGoneActions(l10n, entries, entry);
      case EntryError.tagGone:
        title = l10n.resolveTagGoneTitle;
        body = l10n.resolveTagGoneBody;
        actions = _tagGoneActions(l10n, entries, entry);
      case EntryError.tagRejected:
        title = l10n.resolveTagRejectedTitle;
        body = l10n.resolveTagRejectedBody;
        actions = _tagGoneActions(l10n, entries, entry, rejected: true);
      case EntryError.merchantGone:
      case EntryError.merchantRejected:
        final gone = code == EntryError.merchantGone;
        title = gone
            ? l10n.resolveMerchantGoneTitle
            : l10n.resolveMerchantRejectedTitle;
        body = gone
            ? l10n.resolveMerchantGoneBody
            : l10n.resolveMerchantRejectedBody;
        actions = _merchantActions(l10n, entries, entry);
      default:
        title = l10n.resolveCategoryGoneTitle;
        body = l10n.resolveCategoryGoneBody;
        actions = _categoryGoneActions(l10n, entries, entry);
    }

    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.resolveTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Semantics(
              header: true,
              child: Text(title, style: textTheme.titleLarge),
            ),
            const SizedBox(height: 8),
            Text(body),
            if (entry.isTransferHalf) ...[
              const SizedBox(height: 8),
              Text(l10n.resolveTransferHalfNote),
            ],
            const SizedBox(height: 16),
            _VersionCard(
              heading: l10n.resolvePhoneVersion,
              version: _phoneVersion(entry),
              other: showVersions ? entry.serverVersion : null,
              showCategory: !entry.isTransferHalf,
            ),
            if (showVersions) ...[
              const SizedBox(height: 12),
              _VersionCard(
                heading: l10n.resolveServerVersion,
                version: entry.serverVersion!,
                other: _phoneVersion(entry),
                showCategory: !entry.isTransferHalf,
              ),
            ],
            const SizedBox(height: 24),
            ...actions,
          ],
        ),
      ),
    );
  }

  /// What the phone holds for [entry], in the shape of a server version, so the
  /// two can be shown the same way.
  static ServerVersion _phoneVersion(Entry entry) => ServerVersion(
    date: entry.date,
    amountCents: entry.amountCents,
    income: entry.isCredit,
    currency: entry.currency,
    name: entry.name,
    accountId: entry.accountId,
    categoryId: entry.categoryId,
  );

  // ---- The choices ---------------------------------------------------------

  List<Widget> _conflictActions(
    AppLocalizations l10n,
    EntriesController entries,
    Entry entry,
  ) => [
    _Choice(
      primary: true,
      label: l10n.resolveKeepPhone,
      hint: l10n.resolveKeepPhoneHint,
      onPressed: _busy
          ? null
          : () => _run(
              () => entries.keepPhoneVersion(entry.localId),
              l10n.resolveSaved,
            ),
    ),
    // Not for a transfer half: taking the server's version of one half would
    // leave the two halves different. "Edit…" starts from the server's version
    // and changes both.
    if (entry.serverVersion != null) ...[
      if (!entry.isTransferHalf)
        _Choice(
          label: l10n.resolveKeepServer,
          hint: l10n.resolveKeepServerHint,
          onPressed: _busy
              ? null
              : () => _run(
                  () => entries.keepServerVersion(entry.localId),
                  l10n.resolveSavedServer,
                ),
        ),
      _Choice(
        label: l10n.resolveEdit,
        hint: l10n.resolveEditHint,
        onPressed: _busy
            ? null
            : () => openPane<void>(
                context,
                EntryFormScreen(
                  editLocalId: entry.localId,
                  fromServerVersion: true,
                ),
                isEditor: true,
              ),
      ),
    ] else
      _Choice(
        label: l10n.resolveEdit,
        hint: '',
        onPressed: _busy
            ? null
            : () => openPane<void>(
                context,
                EntryFormScreen(editLocalId: entry.localId),
                isEditor: true,
              ),
      ),
  ];

  List<Widget> _goneActions(
    AppLocalizations l10n,
    EntriesController entries,
    Entry entry,
  ) => [
    _Choice(
      primary: true,
      label: l10n.resolveRecreate,
      hint: l10n.resolveRecreateHint,
      onPressed: _busy
          ? null
          : () =>
                _run(() => entries.recreate(entry.localId), l10n.resolveSaved),
    ),
    if (entry.isTransferHalf)
      // "Discard" would leave the other half alone on the server.
      _Choice(
        label: l10n.resolveTransferDelete,
        hint: l10n.resolveTransferDeleteHint,
        onPressed: _busy ? null : () => _deleteAnyway(l10n, entries, entry),
      )
    else
      _Choice(
        label: l10n.resolveDiscard,
        hint: l10n.resolveDiscardHint,
        onPressed: _busy
            ? null
            : () async {
                final confirmed = await confirmDestructive(
                  context,
                  title: l10n.resolveDiscardConfirmTitle,
                  body: l10n.resolveDiscardConfirmBody,
                  action: l10n.resolveDiscard,
                );
                if (confirmed) {
                  await _run(
                    () => entries.discard(entry.localId),
                    l10n.resolveSavedDiscarded,
                  );
                }
              },
      ),
  ];

  List<Widget> _deleteConflictActions(
    AppLocalizations l10n,
    EntriesController entries,
    Entry entry,
  ) => [
    _Choice(
      primary: true,
      destructive: true,
      label: l10n.resolveDeleteAnyway,
      hint: '',
      onPressed: _busy ? null : () => _deleteAnyway(l10n, entries, entry),
    ),
    // Not for a transfer half: the other half is deleted too.
    if (entry.serverVersion != null && !entry.isTransferHalf)
      _Choice(
        label: l10n.resolveKeepIt,
        hint: l10n.resolveKeepItHint,
        onPressed: _busy
            ? null
            : () => _run(
                () => entries.keepServerVersion(entry.localId),
                l10n.resolveSavedServer,
              ),
      ),
  ];

  /// Deletes the entry (for a transfer half: the whole transfer) although the
  /// server has a version the phone did not see.
  Future<void> _deleteAnyway(
    AppLocalizations l10n,
    EntriesController entries,
    Entry entry,
  ) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final result = await entries.delete(entry.localId);
    if (!mounted) return;
    _close(null);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.entryDeleteSending)));
    final report = await result.sending;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(deleteReportText(l10n, report))));
  }

  /// The other accounts the entry may go to: the ones the phone shows, that the
  /// server still has, in the same currency (the amount is kept as typed).
  List<Account> _replacementAccounts(
    AccountsController accounts,
    Entry entry,
  ) => [
    for (final a in accounts.added)
      if (!a.isGone &&
          a.id != entry.accountId &&
          a.id !=
              context.read<EntriesController>().partnerOf(entry)?.accountId &&
          a.currency == entry.currency)
        a,
  ];

  List<Widget> _accountGoneActions(
    AppLocalizations l10n,
    EntriesController entries,
    Entry entry,
  ) {
    // A transfer with one half left cannot be repaired by choosing an account:
    // all that is left to do with it is to delete it.
    if (entry.isTransferHalf &&
        entries.findTransfer(entry.transferGroupId)?.complete != true) {
      return [
        Text(l10n.entryTransferOneHalfBody),
        const SizedBox(height: 16),
        _Choice(
          primary: true,
          destructive: true,
          label: l10n.resolveTransferDelete,
          hint: l10n.resolveTransferDeleteHint,
          onPressed: _busy ? null : () => _deleteAnyway(l10n, entries, entry),
        ),
      ];
    }
    final candidates = _replacementAccounts(
      context.watch<AccountsController>(),
      entry,
    );
    if (candidates.isEmpty) {
      return [Text(l10n.resolveNoAccounts)];
    }
    final picked = candidates.any((a) => a.id == _pickedAccountId)
        ? _pickedAccountId
        : null;
    return [
      DropdownButtonFormField<String>(
        key: ValueKey('replacement-account-$picked'),
        initialValue: picked,
        isExpanded: true,
        decoration: InputDecoration(labelText: l10n.entryAccountLabel),
        items: [
          for (final a in candidates)
            DropdownMenuItem(
              value: a.id,
              child: Text(a.name, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: _busy
            ? null
            : (value) => setState(() => _pickedAccountId = value),
      ),
      const SizedBox(height: 16),
      _Choice(
        primary: true,
        label: l10n.resolveUseAccount,
        hint: '',
        onPressed: _busy || picked == null
            ? null
            : () => _run(() async {
                final transfer = entries.findTransfer(entry.transferGroupId);
                if (entry.isTransferHalf) {
                  if (transfer == null || !transfer.complete) return false;
                  final result = await entries.saveTransferEdit(
                    transfer.groupId,
                    _transferDraftWith(
                      context.read<AccountsController>(),
                      transfer,
                      entry,
                      picked,
                    ),
                  );
                  return result.saved;
                }
                final result = await entries.saveEdit(
                  entry.localId,
                  _draftFrom(entry, accountId: picked),
                );
                return result.saved;
              }, l10n.resolveSaved),
      ),
    ];
  }

  /// The transfer as it is, with the account of [half] replaced.
  static TransferDraft _transferDraftWith(
    AccountsController accounts,
    Transfer transfer,
    Entry half,
    String accountId,
  ) {
    final out = transfer.out!;
    final into = transfer.into!;
    final fromId = half.type == EntryType.transferOut
        ? accountId
        : out.accountId;
    final toId = half.type == EntryType.transferIn ? accountId : into.accountId;
    final fromName = accounts.accountName(fromId) ?? '';
    final toName = accounts.accountName(toId) ?? '';
    final typed = transfer.typedNote(
      fromName: accounts.accountName(out.accountId),
      toName: accounts.accountName(into.accountId),
    );
    final names = transferHalfNames(
      note: typed ?? '',
      fromName: fromName,
      toName: toName,
    );
    return TransferDraft(
      fromAccountId: fromId,
      toAccountId: toId,
      currency: out.currency,
      amountCents: out.amountCents,
      date: out.date,
      outName: names.out,
      inName: names.into,
    );
  }

  List<Widget> _categoryGoneActions(
    AppLocalizations l10n,
    EntriesController entries,
    Entry entry,
  ) {
    final picked = entries.categories.any((c) => c.id == _pickedCategoryId)
        ? _pickedCategoryId
        : null;
    final label = [
      for (final c in entries.categories)
        if (c.id == picked) c.label,
    ].firstOrNull;
    return [
      InkWell(
        onTap: _busy
            ? null
            : () async {
                final id = await Navigator.of(context).push<String>(
                  MaterialPageRoute(
                    builder: (_) => CategoryPickerScreen(selectedId: picked),
                  ),
                );
                if (id != null && mounted) {
                  setState(() => _pickedCategoryId = id);
                }
              },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: l10n.entryCategoryLabel,
            suffixIcon: const Icon(Icons.arrow_drop_down),
          ),
          child: Text(label ?? l10n.entryCategoryChoose),
        ),
      ),
      const SizedBox(height: 16),
      _Choice(
        primary: true,
        label: l10n.resolveUseCategory,
        hint: '',
        onPressed: _busy || picked == null
            ? null
            : () => _run(() async {
                final result = await entries.saveEdit(
                  entry.localId,
                  _draftFrom(entry, categoryId: picked),
                );
                return result.saved;
              }, l10n.resolveSaved),
      ),
    ];
  }

  List<Widget> _tagGoneActions(
    AppLocalizations l10n,
    EntriesController entries,
    Entry entry, {
    bool rejected = false,
  }) {
    final lookups = context.watch<LookupsController>();
    // For a refused new tag, the tags made on the phone leave the entry.
    final gone = {
      for (final id in entry.tagIds)
        if (rejected
            ? (lookups.tagById(id)?.isPending ?? false)
            : (lookups.tagById(id)?.isGone ?? false))
          id,
    };
    return [
      _Choice(
        primary: true,
        label: rejected ? l10n.resolveRemoveNewTags : l10n.resolveRemoveTags,
        hint: '',
        onPressed: _busy
            ? null
            : () => _run(
                () => entries.removeTags(entry.localId, gone),
                l10n.resolveSaved,
              ),
      ),
    ];
  }

  List<Widget> _merchantActions(
    AppLocalizations l10n,
    EntriesController entries,
    Entry entry,
  ) {
    final lookups = context.watch<LookupsController>();
    final picked = lookups.merchants.any((m) => m.id == _pickedMerchantId)
        ? _pickedMerchantId
        : null;
    final label = lookups.merchantById(picked)?.name;
    return [
      InkWell(
        onTap: _busy
            ? null
            : () async {
                final choice = await Navigator.of(context).push<MerchantPick>(
                  MaterialPageRoute(
                    builder: (_) => MerchantPickerScreen(
                      selectedId: picked,
                      canClear: false,
                    ),
                  ),
                );
                if (choice is ExistingMerchant && mounted) {
                  setState(() => _pickedMerchantId = choice.id);
                }
              },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: l10n.entryMerchantLabel,
            suffixIcon: const Icon(Icons.arrow_drop_down),
          ),
          child: Text(label ?? l10n.entryMerchantChoose),
        ),
      ),
      const SizedBox(height: 16),
      _Choice(
        primary: true,
        label: l10n.resolveUseMerchant,
        hint: '',
        onPressed: _busy || picked == null
            ? null
            : () => _run(
                () => entries.replaceMerchant(entry.localId, picked),
                l10n.resolveSaved,
              ),
      ),
      // An entry that the server has cannot lose its merchant through the API.
      if (entry.serverId == null) ...[
        const SizedBox(height: 16),
        _Choice(
          label: l10n.resolveNoMerchant,
          hint: '',
          onPressed: _busy
              ? null
              : () => _run(
                  () => entries.replaceMerchant(entry.localId, null),
                  l10n.resolveSaved,
                ),
        ),
      ],
    ];
  }

  /// The entry as it is, with one field replaced.
  static EntryDraft _draftFrom(
    Entry entry, {
    String? accountId,
    String? categoryId,
  }) => EntryDraft(
    type: entry.type,
    accountId: accountId ?? entry.accountId,
    currency: entry.currency,
    amountCents: entry.amountCents,
    date: entry.date,
    categoryId: categoryId ?? entry.categoryId ?? '',
    name: entry.name,
    merchantId: entry.merchantId,
    newMerchantName: entry.newMerchantName,
    tagIds: entry.tagIds,
  );
}

/// One button with a sentence under it that says what it does.
class _Choice extends StatelessWidget {
  const _Choice({
    required this.label,
    required this.hint,
    required this.onPressed,
    this.primary = false,
    this.destructive = false,
  });

  final String label;
  final String hint;
  final VoidCallback? onPressed;
  final bool primary;

  /// Deletes something: in the error colour, like every such button.
  final bool destructive;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final button = primary
        ? FilledButton(
            style: destructive ? destructiveFilledStyle(context) : null,
            onPressed: onPressed,
            child: Text(label),
          )
        : OutlinedButton(
            style: destructive ? destructiveOutlinedStyle(context) : null,
            onPressed: onPressed,
            child: Text(label),
          );
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          button,
          if (hint.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                hint,
                style: textTheme.bodySmall,
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }
}

/// One version of an entry as a small table. Lines that differ from [other]
/// are in bold with a marker, so the difference is not only a colour.
class _VersionCard extends StatelessWidget {
  const _VersionCard({
    required this.heading,
    required this.version,
    required this.other,
    this.showCategory = true,
  });

  final String heading;
  final ServerVersion version;
  final ServerVersion? other;

  /// A transfer has no category.
  final bool showCategory;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final textTheme = Theme.of(context).textTheme;
    final accounts = context.watch<AccountsController>();
    final entries = context.watch<EntriesController>();

    String amountOf(ServerVersion v) => accounts.money.format(
      Money(v.income ? v.amountCents : -v.amountCents, v.currency),
    );
    String dateOf(ServerVersion v) {
      final date = parseIsoDate(v.date);
      return date == null ? v.date : formatSureDate(date, entries.dateFormat);
    }

    String accountOf(ServerVersion v) =>
        accounts.accountName(v.accountId) ?? l10n.waitingUnknownAccount;
    String categoryOf(ServerVersion v) =>
        categoryText(l10n, entries, v.categoryId);

    final rows = <_Line>[
      _Line(
        l10n.entryAmountLabel,
        amountOf(version),
        other != null && amountOf(other!) != amountOf(version),
      ),
      _Line(
        l10n.entryDateLabel,
        dateOf(version),
        other != null && other!.date != version.date,
      ),
      _Line(
        l10n.entryAccountLabel,
        accountOf(version),
        other != null && other!.accountId != version.accountId,
      ),
      if (showCategory)
        _Line(
          l10n.entryCategoryLabel,
          categoryOf(version),
          other != null && other!.categoryId != version.categoryId,
        ),
      _Line(
        l10n.resolveNote,
        version.name,
        other != null && other!.name != version.name,
      ),
    ];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Semantics(
              header: true,
              child: Text(heading, style: textTheme.titleSmall),
            ),
            const SizedBox(height: 8),
            for (final row in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Wider with large text, so "Description" does not break
                    // in the middle.
                    SizedBox(
                      width: MediaQuery.textScalerOf(context)
                          .scale(96)
                          .clamp(96, 140),
                      child: Text(row.label, style: textTheme.bodySmall),
                    ),
                    Expanded(
                      child: Text(
                        row.different ? '${row.value}  ◀' : row.value,
                        style: row.different
                            ? textTheme.bodyLarge?.copyWith(
                                fontWeight: FontWeight.w700,
                              )
                            : textTheme.bodyLarge,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Line {
  const _Line(this.label, this.value, this.different);

  final String label;
  final String value;
  final bool different;
}

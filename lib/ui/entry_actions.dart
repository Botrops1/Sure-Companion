import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/entry.dart';
import '../l10n/app_localizations.dart';
import '../state/entries_controller.dart';
import '../data/repo/entries_repository.dart' show DeleteOutcome;
import 'entry_form_screen.dart';
import 'l10n_text.dart';
import 'resolve_screen.dart';
import 'widgets/destructive.dart';

/// What happens when the user taps an entry (history, waiting list): an entry
/// that needs a decision opens the resolve screen, a normal one opens the edit
/// form, and one that is only shown (a split or a transfer from the web app)
/// says why it cannot be changed here.
Future<void> openEntry(BuildContext context, Entry entry) async {
  final navigator = Navigator.of(context);
  final needsDecision =
      entry.needsAttention && EntryError.needsResolving(entry.lastError);
  // A transfer is changed as a whole. With one half left there is nothing to
  // change, only to delete.
  if (entry.isTransferHalf && !needsDecision && entry.canEdit) {
    final transfer = context.read<EntriesController>().findTransfer(
      entry.transferGroupId,
    );
    if (transfer == null || !transfer.complete) {
      await showOneHalfOfTransfer(context, entry);
      return;
    }
  }
  // An entry whose delete is on its way (or ran into trouble) has nothing left
  // to change.
  if (!entry.canEdit && !needsDecision && !entry.isReadOnly) return;
  if (needsDecision) {
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => ResolveScreen(localId: entry.localId),
      ),
    );
  } else if (entry.canEdit) {
    await navigator.push(
      MaterialPageRoute<void>(
        builder: (_) => EntryFormScreen(editLocalId: entry.localId),
      ),
    );
  } else {
    await showReadOnlyReason(context, entry);
  }
}

/// "Only shown here": why this entry cannot be changed on the phone.
Future<void> showReadOnlyReason(BuildContext context, Entry entry) {
  final l10n = AppLocalizations.of(context);
  final text = switch (entry.readOnlyReason) {
    EntryReadOnly.webTransfer => l10n.historyReadOnlyTransfer,
    EntryReadOnly.older => l10n.historyReadOnlyOlder,
    _ => l10n.historyReadOnlySplit,
  };
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.historyReadOnlyTitle),
      content: Text(text),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.historyOk),
        ),
      ],
    ),
  );
}

/// A transfer of which only one half is left on the phone: it cannot be
/// changed, only deleted.
Future<void> showOneHalfOfTransfer(BuildContext context, Entry entry) async {
  final l10n = AppLocalizations.of(context);
  final controller = context.read<EntriesController>();
  final messenger = ScaffoldMessenger.of(context);
  final delete = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.entryTransferOneHalfTitle),
      content: Text(l10n.entryTransferOneHalfBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          style: destructiveFilledStyle(context),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.entryDelete),
        ),
      ],
    ),
  );
  if (delete != true) return;
  final result = await controller.delete(entry.localId);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(
          result.outcome == DeleteOutcome.removedLocally
              ? l10n.entryDeleted
              : l10n.entryDeleteSending,
        ),
      ),
    );
}

/// "Delete this entry?". True when the user confirmed. The wording says what
/// really happens: an entry that never reached the server is just removed from
/// the phone; any other is removed on the server too, when it can be reached.
/// For a transfer both halves are meant.
Future<bool> confirmDelete(BuildContext context, Entry entry) async {
  final l10n = AppLocalizations.of(context);
  final transfer = entry.isTransferHalf
      ? context.read<EntriesController>().findTransfer(entry.transferGroupId)
      : null;
  final halves = transfer?.halves.toList() ?? [entry];
  final neverSent = halves.every(
    (h) => h.serverId == null && h.attempt == SendAttempt.none,
  );
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(
        transfer == null
            ? l10n.entryDeleteConfirmTitle
            : l10n.entryTransferDeleteConfirmTitle,
      ),
      content: Text(
        neverSent
            ? l10n.entryDeleteConfirmNever
            : transfer == null
            ? l10n.entryDeleteConfirmOnServer
            : l10n.entryTransferDeleteConfirmOnServer,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          style: destructiveFilledStyle(context),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.entryDelete),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

/// Deletes [entry] (the user has confirmed) and tells what became of it. It
/// takes everything it needs from [context] before the first wait, so it can
/// run while the screen that started it closes.
Future<void> deleteEntryAndTell(BuildContext context, Entry entry) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final controller = context.read<EntriesController>();
  final result = await controller.delete(entry.localId);
  switch (result.outcome) {
    case DeleteOutcome.notAllowed:
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.entryNotEditable)));
    case DeleteOutcome.removedLocally:
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.entryDeleted)));
    case DeleteOutcome.queued:
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(l10n.entryDeleteSending),
            duration: const Duration(seconds: 30),
          ),
        );
      final report = await result.sending;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(deleteReportText(l10n, report)),
            duration: Duration(seconds: report == DeleteReport.done ? 4 : 10),
            showCloseIcon: report != DeleteReport.done,
          ),
        );
  }
}

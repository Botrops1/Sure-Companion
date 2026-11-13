import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../domain/entry.dart';
import '../l10n/app_localizations.dart';
import '../state/entries_controller.dart';
import '../data/repo/entries_repository.dart' show DeleteOutcome;
import 'entry_form_screen.dart';
import 'l10n_text.dart';
import 'resolve_screen.dart';

/// What happens when the user taps an entry (history, waiting list): an entry
/// that needs a decision opens the resolve screen, a normal one opens the edit
/// form, and one that is only shown (a split or a transfer from the web app)
/// says why it cannot be changed here.
Future<void> openEntry(BuildContext context, Entry entry) async {
  final navigator = Navigator.of(context);
  final needsDecision =
      entry.needsAttention && EntryError.needsResolving(entry.lastError);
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
  final text = entry.readOnlyReason == EntryReadOnly.webTransfer
      ? l10n.historyReadOnlyTransfer
      : l10n.historyReadOnlySplit;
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

/// "Delete this entry?". True when the user confirmed. The wording says what
/// really happens: an entry that never reached the server is just removed from
/// the phone; any other is removed on the server too, when it can be reached.
Future<bool> confirmDelete(BuildContext context, Entry entry) async {
  final l10n = AppLocalizations.of(context);
  final neverSent = entry.serverId == null && entry.attempt == SendAttempt.none;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.entryDeleteConfirmTitle),
      content: Text(
        neverSent
            ? l10n.entryDeleteConfirmNever
            : l10n.entryDeleteConfirmOnServer,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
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

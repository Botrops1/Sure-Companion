import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// Buttons that delete or remove something use the error colour, on every
/// screen (issue #86, interface review U26), so they are never mistaken for an
/// ordinary action.

/// For a [FilledButton] that confirms a delete or a remove.
ButtonStyle destructiveFilledStyle(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return FilledButton.styleFrom(
    backgroundColor: scheme.error,
    foregroundColor: scheme.onError,
  );
}

/// For an [OutlinedButton] that starts a delete or a remove.
ButtonStyle destructiveOutlinedStyle(BuildContext context) {
  final scheme = Theme.of(context).colorScheme;
  return OutlinedButton.styleFrom(
    foregroundColor: scheme.error,
    side: BorderSide(color: scheme.error),
  );
}

/// Asks before something is deleted, removed or thrown away, with the same
/// dialog everywhere: a question as the title, what happens in the text, and
/// [action] in the error colour. True when the user agreed.
Future<bool> confirmDestructive(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
  String? cancel,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(cancel ?? AppLocalizations.of(context).commonCancel),
        ),
        FilledButton(
          key: const Key('confirm-destructive'),
          style: destructiveFilledStyle(context),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(action),
        ),
      ],
    ),
  );
  return confirmed ?? false;
}

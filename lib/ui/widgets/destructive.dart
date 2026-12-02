import 'package:flutter/material.dart';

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

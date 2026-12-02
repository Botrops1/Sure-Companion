import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';

/// An ⓘ button that shows a longer explanation in a dialog. Screens keep their
/// texts short (at most two lines under a title, issue #87, interface review
/// U20); the full explanation, privacy notes included, stays one tap away.
class InfoButton extends StatelessWidget {
  const InfoButton({super.key, required this.title, required this.text});

  /// What the explanation is about; the dialog's title, and in the button's
  /// tooltip ("More about …").
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return IconButton(
      icon: const Icon(Icons.info_outline),
      tooltip: l10n.infoMoreAbout(title),
      onPressed: () => showInfo(context, title: title, text: text),
    );
  }
}

/// Shows [text] in a dialog with [title] and a Close button.
Future<void> showInfo(
  BuildContext context, {
  required String title,
  required String text,
}) {
  final l10n = AppLocalizations.of(context);
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: SingleChildScrollView(child: Text(text)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonClose),
        ),
      ],
    ),
  );
}

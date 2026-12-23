import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/connection_controller.dart';
import 'l10n_text.dart';
import 'sign_in_screen.dart';
import 'widgets/page_padding.dart';

/// Paste the API key. It is checked against the server first and stored only
/// if the server accepts it (plan section 13, screen 2).
class ApiKeyScreen extends StatefulWidget {
  const ApiKeyScreen({super.key});

  @override
  State<ApiKeyScreen> createState() => _ApiKeyScreenState();
}

class _ApiKeyScreenState extends State<ApiKeyScreen> {
  final _field = TextEditingController();
  bool _hidden = true;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    final controller = context.read<ConnectionController>();
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() {
      _busy = true;
      _error = null;
    });
    var result = await controller.submitKey(_field.text);
    if (!mounted) return;

    if (result == KeySubmitResult.needsFamilyConfirmation) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.differentFamilyTitle),
          content: Text(l10n.differentFamilyBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.differentFamilyContinue),
            ),
          ],
        ),
      );
      if (!mounted) return;
      if (confirmed != true) {
        setState(() => _busy = false);
        return;
      }
      result = await controller.submitKey(_field.text, allowFamilyChange: true);
      if (!mounted) return;
    }

    if (result == KeySubmitResult.success) {
      _field.clear();
      messenger.showSnackBar(
        SnackBar(
          content: Text(l10n.keyConnectedSnack(controller.familyName ?? '')),
        ),
      );
      navigator.pop();
      return;
    }
    setState(() {
      _busy = false;
      _error = keySubmitErrorText(l10n, result);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.keyTitle)),
      body: ListView(
        padding: pagePadding(context, const EdgeInsets.all(16)),
        children: [
          Text(l10n.keyGuideTitle, style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(l10n.keyGuideSteps, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 20),
          TextField(
            controller: _field,
            enabled: !_busy,
            obscureText: _hidden,
            autocorrect: false,
            enableSuggestions: false,
            // Keeps the keyboard from learning or suggesting the key.
            keyboardType: TextInputType.visiblePassword,
            autofillHints: const [],
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _busy ? null : _connect(),
            decoration: InputDecoration(
              labelText: l10n.keyFieldLabel,
              errorText: _error,
              errorMaxLines: 5,
              suffixIcon: IconButton(
                tooltip: _hidden ? l10n.keyShow : l10n.keyHide,
                icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
                onPressed: () => setState(() => _hidden = !_hidden),
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _connect,
            child: _busy
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          l10n.keyChecking,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  )
                : Text(l10n.keyConnect),
          ),
          const SizedBox(height: 8),
          // The second way in (issue #15). Replaces this screen, so after a
          // login the user lands where they started.
          TextButton(
            onPressed: _busy
                ? null
                : () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => const SignInScreen(),
                    ),
                  ),
            child: Text(l10n.keyUseLoginInstead),
          ),
        ],
      ),
    );
  }
}

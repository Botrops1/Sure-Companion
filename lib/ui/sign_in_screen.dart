import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/connection_controller.dart';

/// Email and password sign-in (issue #15), the second way in beside the API key.
///
/// The screen warns first, in plain words, that this login cannot be switched
/// off for one phone. The email and password live only in these text fields and
/// in one request; the controller keeps only what the server returns. When the
/// account has two-factor sign-in, the second step asks for the code (the
/// password stays in the field for that one call and is cleared afterwards).
class SignInScreen extends StatefulWidget {
  const SignInScreen({super.key});

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _code = TextEditingController();
  bool _passwordHidden = true;
  bool _busy = false;
  bool _needsCode = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    final controller = context.read<ConnectionController>();
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);

    setState(() {
      _busy = true;
      _error = null;
    });
    var result = await controller.signIn(
      email: _email.text,
      password: _password.text,
      otpCode: _needsCode ? _code.text : null,
    );
    if (!mounted) return;

    if (result == SignInResult.needsFamilyConfirmation) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(l10n.differentFamilyTitle),
          content: Text(l10n.differentFamilyLoginBody),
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
        controller.discardPendingSignIn();
        setState(() => _busy = false);
        return;
      }
      result = await controller.confirmPendingSignIn();
      if (!mounted) return;
    }

    switch (result) {
      case SignInResult.success:
        // Nothing of what was typed is kept.
        _email.clear();
        _password.clear();
        _code.clear();
        messenger.showSnackBar(
          SnackBar(
            content: Text(l10n.keyConnectedSnack(controller.familyName ?? '')),
          ),
        );
        navigator.pop();
        return;
      case SignInResult.needsCode:
        setState(() {
          _busy = false;
          _needsCode = true;
          _code.clear();
        });
        return;
      case SignInResult.wrongCredentials:
      case SignInResult.invalidFormat:
      case SignInResult.wrongCode:
      case SignInResult.loginDisabled:
      case SignInResult.offline:
      case SignInResult.certificateProblem:
      case SignInResult.insecureAddress:
      case SignInResult.rateLimited:
      case SignInResult.serverProblem:
      case SignInResult.needsFamilyConfirmation:
        setState(() {
          _busy = false;
          _error = _errorText(l10n, result);
        });
    }
  }

  String _errorText(AppLocalizations l10n, SignInResult result) =>
      switch (result) {
        SignInResult.invalidFormat => l10n.signInErrorFormat,
        SignInResult.wrongCredentials => l10n.signInErrorCredentials,
        SignInResult.wrongCode => l10n.signInErrorCode,
        SignInResult.loginDisabled => l10n.signInErrorDisabled,
        SignInResult.offline => l10n.signInErrorOffline,
        SignInResult.certificateProblem => l10n.signInErrorCertificate,
        SignInResult.insecureAddress => l10n.signInErrorInsecureAddress,
        SignInResult.rateLimited => l10n.signInErrorRateLimited,
        SignInResult.serverProblem ||
        SignInResult.needsFamilyConfirmation ||
        SignInResult.needsCode ||
        SignInResult.success => l10n.signInErrorServer,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.signInTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: theme.colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.signInWarningTitle,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: theme.colorScheme.onErrorContainer,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l10n.signInWarning,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onErrorContainer,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(l10n.signInPrivacy, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 20),
          TextField(
            controller: _email,
            enabled: !_busy && !_needsCode,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.emailAddress,
            autofillHints: const [],
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: l10n.signInEmail,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _password,
            enabled: !_busy && !_needsCode,
            obscureText: _passwordHidden,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.visiblePassword,
            autofillHints: const [],
            textInputAction: _needsCode
                ? TextInputAction.next
                : TextInputAction.done,
            onSubmitted: (_) => _busy || _needsCode ? null : _signIn(),
            decoration: InputDecoration(
              labelText: l10n.signInPassword,
              errorText: _needsCode ? null : _error,
              errorMaxLines: 5,
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                tooltip: _passwordHidden
                    ? l10n.signInShowPassword
                    : l10n.signInHidePassword,
                icon: Icon(
                  _passwordHidden ? Icons.visibility : Icons.visibility_off,
                ),
                onPressed: () =>
                    setState(() => _passwordHidden = !_passwordHidden),
              ),
            ),
          ),
          if (_needsCode) ...[
            const SizedBox(height: 20),
            Semantics(
              header: true,
              child: Text(
                l10n.signInCodeTitle,
                style: theme.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 4),
            Text(l10n.signInCodeHelp, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 12),
            TextField(
              controller: _code,
              enabled: !_busy,
              autofocus: true,
              autocorrect: false,
              enableSuggestions: false,
              keyboardType: TextInputType.number,
              autofillHints: const [],
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _busy ? null : _signIn(),
              decoration: InputDecoration(
                labelText: l10n.signInCode,
                errorText: _error,
                errorMaxLines: 5,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _busy ? null : _signIn,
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
                          l10n.signInChecking,
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  )
                : Text(l10n.signInButton),
          ),
          if (_needsCode)
            TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                      _needsCode = false;
                      _error = null;
                      _code.clear();
                    }),
              child: Text(l10n.signInChangeDetails),
            ),
        ],
      ),
    );
  }
}

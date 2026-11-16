import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/connection_controller.dart';
import '../state/lock_controller.dart';

/// Wraps the whole app (it sits above the Navigator, see `SureCompanionApp`),
/// so while the app is locked **nothing** is visible: not the home screen, not
/// a screen that was open, not a dialog.
///
/// The app underneath is kept (`Offstage`), so after unlocking the user is
/// exactly where they were, with a half-typed entry still in its form. While
/// hidden it is not drawn, not tappable and not read out by screen readers.
class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.child});

  final Widget child;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    context.read<LockController>().localizedReason = AppLocalizations.of(
      context,
    ).lockReason;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lock = context.read<LockController>();
    switch (state) {
      case AppLifecycleState.paused:
        // Hidden or in the background. (Not `inactive`: that also happens
        // while the system's own unlock prompt is on screen.)
        lock.appPaused();
        // A half-typed field must not keep the keyboard up behind the lock.
        FocusManager.instance.primaryFocus?.unfocus();
      case AppLifecycleState.resumed:
        lock.appResumed();
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<LockController>();
    final open = lock.phase == LockPhase.unlocked;
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(offstage: !open, child: widget.child),
        if (lock.phase == LockPhase.loading || lock.phase == LockPhase.checking)
          // Blank, not a spinner on the app's content: nothing to read yet (or
          // the grace period is being checked, which takes a few milliseconds).
          ColoredBox(color: Theme.of(context).colorScheme.surface)
        else if (!open)
          const LockScreen(),
      ],
    );
  }
}

/// "Unlock", or, when the lock setting could not be read, "Try again": that
/// opens the protected storage again (for the lock and for the app below it),
/// so one tap is enough.
Future<void> _retry(BuildContext context, LockController lock) async {
  if (lock.loadFailed) {
    await context.read<ConnectionController>().load();
    await lock.load();
  } else {
    await lock.unlock();
  }
}

/// What the user sees while the app is locked.
class LockScreen extends StatelessWidget {
  const LockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final lock = context.watch<LockController>();
    final String? problem = lock.loadFailed
        ? l10n.lockSettingUnreadable
        : (lock.lastTryFailed ? l10n.lockFailed : null);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 56,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  child: Text(
                    l10n.lockTitle,
                    style: theme.textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                ),
                if (problem != null) ...[
                  const SizedBox(height: 8),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      problem,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: lock.busy ? null : () => _retry(context, lock),
                  child: Text(
                    lock.loadFailed ? l10n.commonRetry : l10n.lockUnlock,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

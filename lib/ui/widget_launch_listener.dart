import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/accounts_controller.dart';
import '../state/entries_controller.dart';
import '../state/lock_controller.dart';
import '../state/lookups_controller.dart';
import '../state/shortcuts_controller.dart';
import '../state/widget_launch_controller.dart';
import 'entry_form_screen.dart';
import 'shortcut_checks.dart';

/// Wraps the home screen and does what a home-screen widget asked for (issue
/// #30), as soon as that is safe: the app lock is open and the phone has read its
/// database (so a shortcut can be checked). Until then the request waits.
///
/// - "Add transaction": the empty entry form.
/// - A shortcut: exactly what a tap on that shortcut on the home screen does
///   (including the question when something it uses is gone).
/// - A shortcut that was deleted meanwhile: a short message, nothing else.
///
/// The form is pushed on top of whatever is showing, so an entry the user is
/// typing is never thrown away.
class WidgetLaunchListener extends StatefulWidget {
  const WidgetLaunchListener({super.key, required this.child});

  final Widget child;

  @override
  State<WidgetLaunchListener> createState() => _WidgetLaunchListenerState();
}

class _WidgetLaunchListenerState extends State<WidgetLaunchListener> {
  bool _scheduled = false;

  void _maybeHandle() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted) return;
      _handle();
    });
  }

  void _handle() {
    final launch = context.read<WidgetLaunchController>();
    if (launch.pending == null) return;
    final lock = context.read<LockController>();
    final shortcuts = context.read<ShortcutsController>();
    final ready =
        lock.phase == LockPhase.unlocked &&
        shortcuts.loaded &&
        context.read<AccountsController>().loaded &&
        context.read<EntriesController>().loaded &&
        context.read<LookupsController>().loaded;
    if (!ready) return;
    final action = launch.take();
    if (action == null) return;
    if (action.isAdd) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const EntryFormScreen()));
      return;
    }
    final shortcut = shortcuts.byId(action.shortcutId);
    if (shortcut == null) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).widgetShortcutGone),
        ),
      );
      return;
    }
    openShortcut(context, shortcut);
  }

  @override
  Widget build(BuildContext context) {
    // Watching makes this rebuild when the request arrives, when the lock opens
    // or when the data has loaded; each of those may be the moment to act.
    context.watch<WidgetLaunchController>();
    context.watch<LockController>();
    context.watch<ShortcutsController>();
    context.watch<AccountsController>();
    context.watch<EntriesController>();
    context.watch<LookupsController>();
    _maybeHandle();
    return widget.child;
  }
}

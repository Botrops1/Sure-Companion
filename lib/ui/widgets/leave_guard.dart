import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../panes.dart';
import 'destructive.dart';

/// Around a form: Back asks first when something was typed or chosen that is
/// not saved yet. An untouched form just closes.
///
/// [current] describes everything the user can change on the form, as text. The
/// guard keeps the first one and compares. [fields] are the form's text fields
/// (a form need not rebuild while the user types).
class LeaveGuard extends StatefulWidget {
  const LeaveGuard({
    super.key,
    required this.current,
    required this.fields,
    required this.child,
    this.saving = false,
    this.onLeave,
  });

  final String Function() current;
  final List<Listenable> fields;

  /// The form is being saved right now: nothing is lost by leaving.
  final bool saving;

  /// How to leave, for a form that is not a page of the app (the widget
  /// settings). Null: the page closes.
  final VoidCallback? onLeave;
  final Widget child;

  @override
  State<LeaveGuard> createState() => _LeaveGuardState();
}

class _LeaveGuardState extends State<LeaveGuard> {
  late final String _opened = widget.current();
  late final Listenable _fields = Listenable.merge(widget.fields);

  bool _changed() => !widget.saving && widget.current() != _opened;

  @override
  void initState() {
    super.initState();
    // Read it now, before the user can change anything.
    _opened;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // With two halves, the other half can replace this form: it asks the same
    // question, and also only when there is something to lose.
    final route = ModalRoute.of(context);
    if (route is PaneRoute) route.hasUnsavedChanges = _changed;
  }

  Future<void> _ask() async {
    final navigator = Navigator.of(context);
    final l10n = AppLocalizations.of(context);
    final leave = await confirmDestructive(
      context,
      title: l10n.discardChangesTitle,
      body: l10n.discardChangesBody,
      action: l10n.discardChangesDiscard,
      cancel: l10n.discardChangesKeep,
    );
    if (!leave || !mounted) return;
    final onLeave = widget.onLeave;
    onLeave == null ? navigator.pop() : onLeave();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _fields,
    builder: (context, child) => PopScope<Object?>(
      canPop: !_changed(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _ask();
      },
      child: child!,
    ),
    child: widget.child,
  );
}

import 'dart:ui' show DisplayFeatureType;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../l10n/app_localizations.dart';
import 'widgets/destructive.dart';

/// Two halves on a wide screen (issue #102): an unfolded foldable or a tablet.
///
/// How it works, in short:
/// - Every screen that opens another one beside it uses [openPane] (or
///   [pushPane]). On a narrow screen that is an ordinary full-screen page.
/// - On a wide screen the **top two pages** of the app are shown side by side:
///   the newest on the right, the one before it on the left. Older pages stay
///   alive but hidden, so folding the phone loses nothing (a half-typed entry
///   included): folded, the newest page simply fills the screen again.
/// - With only the home screen open, the right half shows the history.
/// - Back closes the right half; the left page moves back to the right.
///
/// Pickers (category, merchant, tag, app), the history filter and dialogs stay
/// full-screen, as before.

/// The smallest side, in dp, from which the screen is split. A phone held
/// sideways stays one screen (its smallest side is about 360 to 410 dp);
/// an unfolded foldable (about 670 dp and more) and a tablet are split.
const double twoPaneMinShortestSide = 600;

/// Whether a screen of this size is split in two.
bool isTwoPaneSize(Size size) => size.shortestSide >= twoPaneMinShortestSide;

/// Where the screen is split: the left half's width and the width of the gap
/// (a hinge) between the halves. On a foldable the split is the fold itself,
/// so nothing lies in the crease.
@immutable
class PaneSplit {
  const PaneSplit({required this.leftWidth, required this.gap});

  final double leftWidth;
  final double gap;

  /// The fold or hinge that runs from top to bottom, if Android reports one;
  /// otherwise the middle of the screen.
  factory PaneSplit.of(MediaQueryData data) {
    final size = data.size;
    for (final feature in data.displayFeatures) {
      if (feature.type != DisplayFeatureType.fold &&
          feature.type != DisplayFeatureType.hinge) {
        continue;
      }
      final b = feature.bounds;
      final vertical =
          b.height >= size.height * 0.9 && b.width < size.width / 4;
      final inside = b.left > size.width * 0.2 && b.right < size.width * 0.8;
      if (vertical && inside) {
        return PaneSplit(leftWidth: b.left, gap: b.width);
      }
    }
    return PaneSplit(leftWidth: (size.width / 2).floorToDouble(), gap: 0);
  }

  @override
  bool operator ==(Object other) =>
      other is PaneSplit && other.leftWidth == leftWidth && other.gap == gap;

  @override
  int get hashCode => Object.hash(leftWidth, gap);
}

/// Keeps a copy of the app's page stack (as a [NavigatorObserver]) and tells
/// each page where it stands: 0 = the newest page (right half), 1 = the one
/// before (left half), 2 and more = hidden.
class PaneController extends NavigatorObserver with ChangeNotifier {
  final List<Route<dynamic>> _routes = [];
  bool _wide = false;

  /// Whether the screen is split now. Set by [PaneScope].
  bool get wide => _wide;

  bool _isPane(Route<dynamic> route) =>
      route is PaneRoute ||
      (route is PageRoute && identical(route, _routes.firstOrNull));

  /// 0 for the newest page, 1 for the one below it, and so on; null for a
  /// page that is not (or no longer) in the stack, such as one being closed.
  int? positionOf(Route<dynamic> route) {
    final panes = _routes.where(_isPane).toList();
    final index = panes.indexOf(route);
    return index < 0 ? null : panes.length - 1 - index;
  }

  /// The newest page of the stack, or null.
  Route<dynamic>? get top {
    for (final route in _routes.reversed) {
      if (_isPane(route)) return route;
    }
    return null;
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.add(route);
    _changed();
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _changed();
  }

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) {
    _routes.remove(route);
    _changed();
  }

  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) {
    final index = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (newRoute != null) {
      if (index < 0) {
        _routes.add(newRoute);
      } else {
        _routes[index] = newRoute;
      }
    } else if (index >= 0) {
      _routes.removeAt(index);
    }
    _changed();
  }

  void _setWide(bool wide) {
    if (_wide == wide) return;
    _wide = wide;
    _changed();
  }

  bool _pending = false;

  void _changed() {
    // The stack can change while widgets are being built (the first page is
    // pushed then); listeners are told after that frame instead.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      if (_pending) return;
      _pending = true;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        _pending = false;
        _announce();
      });
      SchedulerBinding.instance.ensureVisualUpdate();
      return;
    }
    _announce();
  }

  void _announce() {
    for (final route in List.of(_routes)) {
      if (route is PaneRoute && route.isActive) route._syncLayout();
    }
    notifyListeners();
  }
}

/// Above the app's Navigator: decides whether the screen is split, and where.
class PaneScope extends StatefulWidget {
  const PaneScope({super.key, required this.controller, required this.child});

  final PaneController controller;
  final Widget child;

  /// The scope above [context], or null (tests that show one screen alone).
  static PaneScopeData? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_PaneInherited>()?.data;

  @override
  State<PaneScope> createState() => _PaneScopeState();
}

/// What a page needs to know to place itself.
@immutable
class PaneScopeData {
  const PaneScopeData({
    required this.controller,
    required this.wide,
    required this.split,
  });

  final PaneController controller;
  final bool wide;
  final PaneSplit split;
}

class _PaneScopeState extends State<PaneScope> {
  @override
  Widget build(BuildContext context) {
    final data = MediaQuery.of(context);
    final wide = isTwoPaneSize(data.size);
    final controller = widget.controller;
    if (controller.wide != wide) {
      // The pages update their own look (opaque or not) after this frame.
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => controller._setWide(wide),
      );
    }
    return ListenableBuilder(
      listenable: controller,
      builder: (context, child) => _PaneInherited(
        data: PaneScopeData(
          controller: controller,
          wide: wide,
          split: PaneSplit.of(data),
        ),
        version: Object(),
        child: child!,
      ),
      child: widget.child,
    );
  }
}

class _PaneInherited extends InheritedWidget {
  const _PaneInherited({
    required this.data,
    required this.version,
    required super.child,
  });

  final PaneScopeData data;

  /// New each time the stack changes, so every page looks again.
  final Object version;

  @override
  bool updateShouldNotify(_PaneInherited old) =>
      old.version != version ||
      old.data.wide != data.wide ||
      old.data.split != data.split;
}

/// A page that can stand in one half of a wide screen. On a narrow screen it
/// looks and moves exactly like a [MaterialPageRoute] (same transitions). It is
/// not one, because a [MaterialPageRoute] must always cover what is below it.
class PaneRoute<T> extends PageRoute<T> with MaterialRouteTransitionMixin<T> {
  PaneRoute({
    required this.builder,
    this.panes,
    this.isEditor = false,
    super.settings,
  });

  /// Builds the page.
  final WidgetBuilder builder;

  @override
  Widget buildContent(BuildContext context) => builder(context);

  @override
  bool get maintainState => true;

  /// Null where there is no [PaneScope]: then always one screen.
  final PaneController? panes;

  /// A form the user types into. Replacing it from the other half asks first,
  /// because what was typed would be lost.
  final bool isEditor;

  /// Set by the form itself (`LeaveGuard`): whether something would be lost.
  /// Null while it did not say: then the question is asked.
  bool Function()? hasUnsavedChanges;

  bool get _wide => panes?.wide ?? false;

  bool get _inLeftHalf => _wide && panes!.positionOf(this) == 1;

  /// Split: the page below must stay visible in the other half.
  @override
  bool get opaque => !_wide;

  /// In the left half a back arrow would close the page on the *right* (Back
  /// always closes the newest page), so it is not shown there.
  @override
  bool get impliesAppBarDismissal =>
      super.impliesAppBarDismissal && !_inLeftHalf;

  /// Split: no invisible barrier over the other half, so it stays tappable.
  @override
  Widget buildModalBarrier() =>
      _wide ? const SizedBox.shrink() : super.buildModalBarrier();

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final scope = PaneScope.maybeOf(context);
    if (scope == null || !scope.wide) {
      return super.buildTransitions(
        context,
        animation,
        secondaryAnimation,
        child,
      );
    }
    // Split: a page never moves away when another opens beside it (that
    // animation is for one screen). The home page places itself (its
    // [PaneFrame] also holds the history).
    if (isFirst) return child;
    return PaneFrame(
      route: this,
      child: FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: child,
      ),
    );
  }

  void _syncLayout() {
    // The overlay draws pages below an opaque one only while it animates;
    // after a fold or unfold the setting must follow.
    final entries = overlayEntries;
    if ((animation?.isCompleted ?? false) && entries.isNotEmpty) {
      entries.first.opaque = opaque;
    }
    changedInternalState();
  }
}

/// Places a page in its half, or hides it, on a wide screen. On a narrow
/// screen it shows [child] as it is.
///
/// [right] is only for the home screen: what the right half shows while the
/// home screen is the newest page (the history). It is kept alive while
/// other pages cover it, so its filter is still there when they close.
class PaneFrame extends StatelessWidget {
  const PaneFrame({
    super.key,
    required this.route,
    required this.child,
    this.right,
  });

  final Route<dynamic>? route;
  final Widget child;
  final Widget? right;

  @override
  Widget build(BuildContext context) {
    final scope = PaneScope.maybeOf(context);
    final route = this.route;
    if (scope == null || !scope.wide || route == null) return child;
    final position = scope.controller.positionOf(route);
    final split = scope.split;
    final right = this.right;
    if (right != null) {
      // The home screen.
      return Stack(
        fit: StackFit.expand,
        children: [
          _Half(
            split: split,
            left: true,
            hidden: position != null && position > 1,
            child: child,
          ),
          _Half(
            split: split,
            left: false,
            hidden: !(position == null || position == 0),
            child: PaneEmbedded(child: right),
          ),
        ],
      );
    }
    final onRight = position == null || position == 0;
    return Stack(
      fit: StackFit.expand,
      children: [
        _Half(
          split: split,
          left: !onRight,
          hidden: position != null && position > 1,
          child: child,
        ),
      ],
    );
  }
}

/// One half: its position, and a [MediaQuery] of its own size, so the page
/// lays itself out for the half and not for the whole screen.
class _Half extends StatelessWidget {
  const _Half({
    required this.split,
    required this.left,
    required this.child,
    this.hidden = false,
  });

  final PaneSplit split;
  final bool left;
  final Widget child;

  /// Kept alive (state, typed text) but not shown and not tappable.
  final bool hidden;

  @override
  Widget build(BuildContext context) {
    final data = MediaQuery.of(context);
    final size = data.size;
    final width = left
        ? split.leftWidth
        : size.width - split.leftWidth - split.gap;
    final inner = MediaQuery(
      data: data
          .removePadding(removeLeft: !left, removeRight: left)
          .removeViewPadding(removeLeft: !left, removeRight: left)
          .copyWith(size: Size(width, size.height), displayFeatures: const []),
      child: Offstage(offstage: hidden, child: child),
    );
    if (left || hidden) {
      return Positioned(
        left: left ? 0 : split.leftWidth + split.gap,
        top: 0,
        bottom: 0,
        width: width,
        child: inner,
      );
    }
    final divider = Theme.of(context).colorScheme.outlineVariant;
    return Positioned(
      left: split.leftWidth,
      top: 0,
      bottom: 0,
      right: 0,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: split.gap == 0
              ? Border(left: BorderSide(color: divider))
              : null,
        ),
        child: Padding(
          padding: EdgeInsets.only(left: split.gap == 0 ? 1 : split.gap),
          child: inner,
        ),
      ),
    );
  }
}

/// Marks a page shown in the home screen's right half (the history), which is
/// not a page of its own. [PaneShiftSource] below it says how to turn it into
/// one when something opens beside it.
class PaneEmbedded extends InheritedWidget {
  const PaneEmbedded({super.key, required super.child});

  static bool isIn(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PaneEmbedded>() != null;

  @override
  bool updateShouldNotify(PaneEmbedded oldWidget) => false;
}

/// Put around a screen that can be shown in the home screen's right half.
/// [build] makes the same screen, in its current state (filter, sort), as a
/// page of its own: when it opens something beside it, it moves to the left
/// half and the new page comes on the right.
class PaneShiftSource extends InheritedWidget {
  const PaneShiftSource({super.key, required this.build, required super.child});

  final Widget Function() build;

  static PaneShiftSource? maybeOf(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PaneShiftSource>();

  @override
  bool updateShouldNotify(PaneShiftSource oldWidget) => false;
}

/// Opens [page] as the next page. On a narrow screen: an ordinary full-screen
/// page. On a wide screen:
/// - from the right half: the right page moves to the left, [page] comes on
///   the right;
/// - from the left half: [page] replaces what the right half shows. A form
///   there is only closed after the user agrees (what was typed would be lost).
///
/// [isEditor]: [page] is such a form. Returns what the page returns, or null
/// when the user chose to keep the form on the right.
Future<T?> openPane<T>(
  BuildContext context,
  Widget page, {
  bool isEditor = false,
}) async {
  final navigator = Navigator.of(context);
  final scope = PaneScope.maybeOf(context);
  final controller = scope?.controller;
  PaneRoute<R> make<R>(Widget p, {bool editor = false}) =>
      PaneRoute<R>(builder: (_) => p, panes: controller, isEditor: editor);
  final route = ModalRoute.of(context);
  if (scope == null || !scope.wide || route == null) {
    return navigator.push<T>(make<T>(page, editor: isEditor));
  }
  final position = scope.controller.positionOf(route);
  if (position == 0 && route.isFirst && PaneEmbedded.isIn(context)) {
    final source = PaneShiftSource.maybeOf(context);
    if (source != null) navigator.push<void>(make<void>(source.build()));
  } else if (position == 1) {
    final ok = await _closeRightHalf(context, scope.controller, route);
    if (!ok) return null;
  }
  return navigator.push<T>(make<T>(page, editor: isEditor));
}

/// Opens [page] on top of whatever is showing, never closing anything (for a
/// home-screen widget's request: a form the user is typing stays).
Future<T?> pushPane<T>(
  BuildContext context,
  Widget page, {
  bool isEditor = false,
}) {
  final controller = PaneScope.maybeOf(context)?.controller;
  return Navigator.of(context).push<T>(
    PaneRoute<T>(builder: (_) => page, panes: controller, isEditor: isEditor),
  );
}

Future<bool> _closeRightHalf(
  BuildContext context,
  PaneController controller,
  Route<dynamic> caller,
) async {
  final navigator = Navigator.of(context);
  while (true) {
    final top = controller.top;
    if (top == null || identical(top, caller)) return true;
    if (top is PaneRoute && top.isEditor) {
      final leave =
          !(top.hasUnsavedChanges?.call() ?? true) ||
          await _confirmLeaveForm(context);
      if (!leave || !context.mounted || !top.isActive) return false;
      navigator.removeRoute(top);
      continue;
    }
    await navigator.maybePop();
    // Still there: the page said no (for example it asked a question).
    if (top.isActive) return false;
    if (!context.mounted) return false;
  }
}

Future<bool> _confirmLeaveForm(BuildContext context) async {
  final l10n = AppLocalizations.of(context);
  final leave = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.paneLeaveFormTitle),
      content: Text(l10n.paneLeaveFormBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(l10n.paneLeaveFormKeep),
        ),
        FilledButton(
          key: const Key('pane-leave-form'),
          style: destructiveFilledStyle(context),
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(l10n.paneLeaveFormLeave),
        ),
      ],
    ),
  );
  return leave ?? false;
}

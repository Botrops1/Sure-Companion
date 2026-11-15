import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/widget_snapshot.dart';
import '../security/home_widgets.dart';

/// Holds what a home-screen widget asked for until the app can do it (issue
/// #30): "Add transaction" or one shortcut. The app may still be locked or still
/// reading its database when the widget is tapped, so the request waits here and
/// `WidgetLaunchListener` carries it out when the home screen is usable.
class WidgetLaunchController extends ChangeNotifier {
  WidgetLaunchController(this._widgets);

  final HomeWidgets _widgets;
  StreamSubscription<WidgetLaunchAction>? _subscription;
  WidgetLaunchAction? _pending;
  bool _disposed = false;

  /// What waits to be done, or null.
  WidgetLaunchAction? get pending => _pending;

  /// Picks up the request that started the app (if a widget did), and listens
  /// for taps while the app is running.
  Future<void> start() async {
    _subscription ??= _widgets.launches.listen(_set);
    final first = await _widgets.takeLaunchAction();
    if (first != null) _set(first);
  }

  void _set(WidgetLaunchAction action) {
    if (_disposed) return;
    _pending = action;
    notifyListeners();
  }

  /// Returns the waiting request and forgets it, so it is done only once.
  WidgetLaunchAction? take() {
    final action = _pending;
    _pending = null;
    return action;
  }

  @override
  void dispose() {
    _disposed = true;
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}

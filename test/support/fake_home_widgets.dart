import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:sure_companion/domain/widget_snapshot.dart';
import 'package:sure_companion/security/home_widgets.dart';

/// Stands in for the Android side of the home-screen widgets: remembers what the
/// app handed over, and lets a test "tap a widget".
class FakeHomeWidgets implements HomeWidgets {
  /// What the widget that started the app asked for (cold start), if any.
  WidgetLaunchAction? initialAction;

  final List<String> updates = [];
  Map<String, Uint8List> lastTiles = const {};
  final StreamController<WidgetLaunchAction> _launches =
      StreamController<WidgetLaunchAction>.broadcast();

  /// The last snapshot as the Kotlin side would read it, or null.
  Map<String, Object?>? get last =>
      updates.isEmpty ? null : jsonDecode(updates.last) as Map<String, Object?>;

  /// Every snapshot written so far, as text (to search for secrets).
  String get everythingWritten => updates.join('\n');

  /// A widget was tapped while the app is running.
  void tap(WidgetLaunchAction action) => _launches.add(action);

  @override
  Stream<WidgetLaunchAction> get launches => _launches.stream;

  @override
  Future<void> update(String snapshotJson, Map<String, Uint8List> tiles) async {
    updates.add(snapshotJson);
    lastTiles = tiles;
  }

  @override
  Future<WidgetLaunchAction?> takeLaunchAction() async {
    final action = initialAction;
    initialAction = null;
    return action;
  }
}

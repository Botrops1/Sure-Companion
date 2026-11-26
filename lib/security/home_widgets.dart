import 'dart:async';

import 'package:flutter/services.dart';

import '../domain/widget_snapshot.dart';

/// The line to the Android home-screen widgets (issue #30).
///
/// The Kotlin side is `WidgetData.kt` and the three widget classes next to
/// `MainActivity.kt`. When it is missing (tests, other platforms) every call
/// does nothing and the app works as before.
abstract class HomeWidgets {
  /// Hands the widgets what they may show ([WidgetSnapshot.toJson]) and one
  /// small picture per shortcut (PNG bytes by shortcut id). Android redraws
  /// every widget on the home screen.
  Future<void> update(String snapshotJson, Map<String, Uint8List> tiles);

  /// What the widget that started the app asked for, once. Null if the app was
  /// started some other way (or the action was already taken).
  Future<WidgetLaunchAction?> takeLaunchAction();

  /// A widget was tapped while the app was already running.
  Stream<WidgetLaunchAction> get launches;
}

class PlatformHomeWidgets implements HomeWidgets {
  PlatformHomeWidgets() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'launchAction') {
        final action = _parse(call.arguments);
        if (action != null) _launches.add(action);
      }
      return null;
    });
  }

  static const MethodChannel _channel = MethodChannel(
    'io.github.botrops1.surecompanion/widgets',
  );

  final StreamController<WidgetLaunchAction> _launches =
      StreamController<WidgetLaunchAction>.broadcast();

  @override
  Stream<WidgetLaunchAction> get launches => _launches.stream;

  @override
  Future<void> update(String snapshotJson, Map<String, Uint8List> tiles) async {
    try {
      await _channel.invokeMethod<void>('update', {
        'json': snapshotJson,
        'tiles': tiles,
      });
    } on MissingPluginException {
      // No native side here (tests, desktop): there are no widgets to draw.
    } on PlatformException {
      // The widgets keep what they showed before. The app itself is unaffected.
    }
  }

  @override
  Future<WidgetLaunchAction?> takeLaunchAction() async {
    try {
      return _parse(await _channel.invokeMethod<Object?>('takeLaunchAction'));
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  static WidgetLaunchAction? _parse(Object? raw) {
    if (raw is! Map) return null;
    final kind = raw['kind'];
    if (kind == 'add') return const WidgetLaunchAction.add();
    if (kind == 'drafts') return const WidgetLaunchAction.drafts();
    final id = raw['shortcutId'];
    if (kind == 'shortcut' && id is String && id.isNotEmpty) {
      return WidgetLaunchAction.shortcut(id);
    }
    final account = raw['accountId'];
    if (kind == 'account' && account is String && account.isNotEmpty) {
      return WidgetLaunchAction.account(account);
    }
    return null;
  }
}

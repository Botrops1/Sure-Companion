import 'dart:async';

import 'package:flutter/services.dart';

/// One notification of a watched app, as the Android listener caught it
/// (decision Q25). Holds private text: never logged.
class NotificationCapture {
  const NotificationCapture({
    required this.id,
    required this.package,
    required this.postedAt,
    required this.title,
    required this.text,
  });

  final String id;
  final String package;
  final DateTime postedAt;
  final String title;
  final String text;
}

/// An app on the phone that can be watched.
class InstalledApp {
  const InstalledApp({required this.package, required this.label});
  final String package;
  final String label;
}

/// What Android says about the listener.
class NotificationReaderStatus {
  const NotificationReaderStatus({
    required this.enabled,
    required this.accessGranted,
  });

  /// The listener component is switched on.
  final bool enabled;

  /// The user allowed notification access in Android's settings.
  final bool accessGranted;

  static const NotificationReaderStatus unavailable = NotificationReaderStatus(
    enabled: false,
    accessGranted: false,
  );
}

/// The line to the Android notification listener (decision Q25). The Kotlin
/// side is `PaymentNotificationListener.kt`, `CaptureStore.kt` and the channel
/// in `MainActivity.kt`. Without it (tests, other platforms) every call does
/// nothing.
abstract class NotificationReader {
  Future<NotificationReaderStatus> status();

  /// Switches the listener component on or off. Off also removes captures
  /// that wait (take them first).
  Future<void> setEnabled(bool enabled);

  /// The apps whose notifications are caught; all others are dropped unread.
  Future<void> setWatched(List<String> packages);

  Future<void> openAccessSettings();

  /// Android's page about this app (for "Allow restricted settings").
  Future<void> openAppInfo();

  Future<List<InstalledApp>> listApps();

  /// Every capture that waits. They stay until [deleteCaptures].
  Future<List<NotificationCapture>> takeCaptures();

  Future<void> deleteCaptures(List<String> ids);

  /// How many captures were dropped (too many waiting, unreadable) since the
  /// last call.
  Future<int> takeDroppedCount();

  /// New captures wait (only while the app runs).
  Stream<void> get changes;
}

class PlatformNotificationReader implements NotificationReader {
  PlatformNotificationReader() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'capturesChanged') _changes.add(null);
      return null;
    });
  }

  static const MethodChannel _channel = MethodChannel(
    'io.github.botrops1.surecompanion/notification_reader',
  );

  final StreamController<void> _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  Future<T?> _call<T>(String method, [Object? arguments]) async {
    try {
      return await _channel.invokeMethod<T>(method, arguments);
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<NotificationReaderStatus> status() async {
    final raw = await _call<Map<Object?, Object?>>('status');
    if (raw == null) return NotificationReaderStatus.unavailable;
    return NotificationReaderStatus(
      enabled: raw['enabled'] == true,
      accessGranted: raw['accessGranted'] == true,
    );
  }

  @override
  Future<void> setEnabled(bool enabled) =>
      _call<void>('setEnabled', {'enabled': enabled});

  @override
  Future<void> setWatched(List<String> packages) =>
      _call<void>('setWatched', {'packages': packages});

  @override
  Future<void> openAccessSettings() => _call<void>('openAccessSettings');

  @override
  Future<void> openAppInfo() => _call<void>('openAppInfo');

  @override
  Future<List<InstalledApp>> listApps() async {
    final raw = await _call<List<Object?>>('listApps') ?? const [];
    return [
      for (final item in raw)
        if (item is Map && item['package'] is String && item['label'] is String)
          InstalledApp(
            package: item['package'] as String,
            label: item['label'] as String,
          ),
    ];
  }

  @override
  Future<List<NotificationCapture>> takeCaptures() async {
    final raw = await _call<List<Object?>>('takeCaptures') ?? const [];
    return [
      for (final item in raw)
        if (item is Map &&
            item['id'] is String &&
            item['package'] is String &&
            item['postedAt'] is int)
          NotificationCapture(
            id: item['id'] as String,
            package: item['package'] as String,
            postedAt: DateTime.fromMillisecondsSinceEpoch(
              item['postedAt'] as int,
            ),
            title: item['title'] is String ? item['title'] as String : '',
            text: item['text'] is String ? item['text'] as String : '',
          ),
    ];
  }

  @override
  Future<void> deleteCaptures(List<String> ids) =>
      _call<void>('deleteCaptures', {'ids': ids});

  @override
  Future<int> takeDroppedCount() async =>
      await _call<int>('takeDroppedCount') ?? 0;
}

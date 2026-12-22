import 'dart:async';

import 'package:sure_companion/security/notification_reader.dart';

/// The Android listener without Android: captures are a list, the switches
/// are fields.
class FakeNotificationReader implements NotificationReader {
  bool enabled = false;
  bool accessGranted = false;
  List<String> watched = const [];
  final List<NotificationCapture> waiting = [];
  int dropped = 0;
  int openedAccessSettings = 0;
  int openedAppInfo = 0;
  List<InstalledApp> installed = const [
    InstalledApp(package: 'com.example.testwallet', label: 'Test Wallet Pay'),
    InstalledApp(package: 'com.example.testbank', label: 'Test Bank'),
  ];

  /// The list of apps cannot be read.
  bool failListApps = false;
  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Like the listener: only watched apps, only while enabled.
  void post(NotificationCapture capture) {
    if (!enabled || !watched.contains(capture.package)) return;
    waiting.add(capture);
    _changes.add(null);
  }

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<NotificationReaderStatus> status() async =>
      NotificationReaderStatus(enabled: enabled, accessGranted: accessGranted);

  @override
  Future<void> setEnabled(bool on) async {
    enabled = on;
    if (!on) waiting.clear();
  }

  @override
  Future<void> setWatched(List<String> packages) async => watched = packages;

  @override
  Future<void> openAccessSettings() async => openedAccessSettings++;

  @override
  Future<void> openAppInfo() async => openedAppInfo++;

  @override
  Future<List<InstalledApp>> listApps() async =>
      failListApps ? throw StateError('no list') : installed;

  @override
  Future<List<NotificationCapture>> takeCaptures() async => [...waiting];

  @override
  Future<void> deleteCaptures(List<String> ids) async =>
      waiting.removeWhere((c) => ids.contains(c.id));

  @override
  Future<int> takeDroppedCount() async {
    final n = dropped;
    dropped = 0;
    return n;
  }
}

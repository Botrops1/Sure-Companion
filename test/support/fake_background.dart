import 'package:sure_companion/background/alert_notifier.dart';
import 'package:sure_companion/background/background_scheduler.dart';
import 'package:sure_companion/domain/background_alert.dart';

/// Android's scheduler, without Android.
class FakeScheduler implements BackgroundScheduler {
  int scheduled = 0;
  int cancelled = 0;

  /// When set, [schedule] fails with it.
  Object? failWith;

  @override
  Future<void> schedule() async {
    final error = failWith;
    if (error != null) throw error;
    scheduled++;
  }

  @override
  Future<void> cancel() async => cancelled++;
}

/// The notification shade, without Android.
class FakeNotifier implements AlertNotifier {
  /// What the user answers to the permission dialog.
  bool permission = true;
  int permissionAsked = 0;

  /// Every notification shown, in order.
  final List<BackgroundAlertReason> shown = [];
  int cleared = 0;

  /// When set, [show] fails with it (for example notifications are blocked).
  Object? showFailsWith;

  @override
  Future<bool> requestPermission() async {
    permissionAsked++;
    return permission;
  }

  @override
  Future<void> show(BackgroundAlertReason reason) async {
    final error = showFailsWith;
    if (error != null) throw error;
    shown.add(reason);
  }

  @override
  Future<void> clear() async => cleared++;
}

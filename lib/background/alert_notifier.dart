import 'dart:ui' show Locale;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../domain/background_alert.dart';
import '../l10n/app_localizations.dart';

/// The phone's notification for the background check (issue #17). Everything
/// that touches the notification package is behind this small interface, so the
/// rules can be tested with a fake.
abstract class AlertNotifier {
  /// Asks Android for the right to show notifications (Android 13 and newer
  /// show a dialog; older versions say yes). True when notifications are allowed.
  Future<bool> requestPermission();

  /// Shows (or replaces) the one warning notification.
  Future<void> show(BackgroundAlertReason reason);

  /// Removes the warning notification, if it is showing.
  Future<void> clear();
}

/// The text of the notification for [reason]. It depends only on the reason:
/// no amounts, names or addresses can get in (CLAUDE.md).
String alertText(AppLocalizations l10n, BackgroundAlertReason reason) {
  switch (reason) {
    case BackgroundAlertReason.needsAttention:
      return l10n.backgroundAlertNeedsAttention;
    case BackgroundAlertReason.keyProblem:
      return l10n.backgroundAlertKeyProblem;
    case BackgroundAlertReason.waitingLong:
      return l10n.backgroundAlertWaitingLong;
  }
}

/// Android notifications through `flutter_local_notifications`. Works in the
/// background isolate too (it has no screen, so the text comes from the English
/// localisation directly).
class LocalAlertNotifier implements AlertNotifier {
  LocalAlertNotifier({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _ready = false;

  /// One notification id: a new warning replaces the old one, they never pile up.
  static const int notificationId = 17;
  static const String channelId = 'entries_not_sent';

  Future<void> _init() async {
    if (_ready) return;
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_check'),
      ),
    );
    _ready = true;
  }

  @override
  Future<bool> requestPermission() async {
    await _init();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    return await android?.requestNotificationsPermission() ?? false;
  }

  @override
  Future<void> show(BackgroundAlertReason reason) async {
    await _init();
    final l10n = lookupAppLocalizations(const Locale('en'));
    await _plugin.show(
      id: notificationId,
      title: l10n.backgroundAlertTitle,
      body: alertText(l10n, reason),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          l10n.backgroundAlertChannelName,
          channelDescription: l10n.backgroundAlertChannelDescription,
          icon: 'ic_stat_check',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
          // Tapping it opens the app and removes it.
          autoCancel: true,
          onlyAlertOnce: true,
          // Nothing private is in the text, but the lock screen shows only
          // "contents hidden" anyway.
          visibility: NotificationVisibility.private,
        ),
      ),
    );
  }

  @override
  Future<void> clear() async {
    await _init();
    await _plugin.cancel(id: notificationId);
  }
}

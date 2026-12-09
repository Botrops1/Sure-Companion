import 'dart:async';

import 'package:flutter/widgets.dart';

import '../data/db/database_opener.dart';
import '../data/repo/drafts_repository.dart';
import '../data/repo/notification_rules_repository.dart';
import '../data/repo/settings_repository.dart';
import '../domain/draft.dart';
import '../domain/entry.dart';
import '../domain/notification_mask.dart';
import '../security/notification_reader.dart';
import '../security/safe_logger.dart';
import '../security/secret_store.dart';

/// Turns notification captures into drafts (decision Q25). Pure, so it can be
/// tested without a phone.
///
/// - A capture of an app that is not watched any more makes nothing.
/// - The app's masks are tried in their order; the first match gives the
///   amount, the merchant, the type and the mask's account and category.
/// - No mask matches: a date-only draft when the app wants reminder drafts,
///   else nothing.
/// - The currency of the amount: the one named in the text, else the mask's
///   account's, else the family's.
List<CapturedDraft> draftsFromCaptures(
  List<NotificationCapture> captures, {
  required List<WatchedApp> apps,
  required List<NotificationMask> masks,
  required String? Function(String accountId) currencyOfAccount,
  required String familyCurrency,
}) {
  final appByPackage = {for (final a in apps) a.package: a};
  final result = <CapturedDraft>[];
  for (final capture in captures) {
    final app = appByPackage[capture.package];
    if (app == null) continue;
    final appMasks = [
      for (final m in masks)
        if (m.package == capture.package) m,
    ];
    final date = isoDate(capture.postedAt);
    final reading = readNotification(appMasks, capture.title, capture.text);
    final DraftContent content;
    if (reading == null) {
      if (!app.reminderDrafts) continue;
      content = DraftContent(type: EntryType.expense, date: date);
    } else {
      final mask = reading.mask;
      final accountId = mask.accountId;
      final currency =
          reading.currency ??
          (accountId == null ? null : currencyOfAccount(accountId)) ??
          familyCurrency;
      final amountText = reading.amountText;
      final cents = amountText == null
          ? null
          : notificationAmountCents(amountText, currency);
      content = DraftContent(
        type: mask.type,
        date: date,
        accountId: accountId,
        categoryId: mask.categoryId,
        amountCents: cents,
        currency: cents == null ? null : currency,
        newMerchantName: reading.merchant,
      );
    }
    result.add(
      CapturedDraft(
        captureId: capture.id,
        content: content,
        sourceApp: capture.package,
        sourceText: [
          capture.title.trim(),
          capture.text.trim(),
        ].where((t) => t.isNotEmpty).join('\n'),
      ),
    );
  }
  return result;
}

/// The "Payment notifications" feature (decision Q25): the switch, the watched
/// apps and their masks, and taking what the Android listener caught.
///
/// Captures are taken when the app starts, when it comes back to the
/// foreground, and when the listener says new ones wait. They become drafts in
/// one database transaction; only then are the capture files deleted. If the
/// database cannot be written, the files stay for the next try.
class NotificationReaderController extends ChangeNotifier
    with WidgetsBindingObserver {
  NotificationReaderController(
    this._reader,
    this._rules,
    this._drafts,
    this._settings, {
    required this.currencyOfAccount,
    required this.familyCurrency,
    SafeLogger? log,
  }) : _log = log ?? SafeLogger.instance {
    _rules.addListener(_rulesChanged);
  }

  /// Key in the `settings` table: `on` while the feature is switched on.
  static const String settingKey = 'notification_reader';

  final NotificationReader _reader;
  final NotificationRulesRepository _rules;
  final DraftsRepository _drafts;
  final SettingsRepository _settings;
  final SafeLogger _log;

  /// The currency of an account the phone knows, or null.
  final String? Function(String accountId) currencyOfAccount;

  /// The family's currency (the last fallback for an amount).
  final String Function() familyCurrency;

  StreamSubscription<void>? _subscription;
  Future<int>? _importing;
  bool _importAgain = false;
  bool _disposed = false;
  bool _started = false;

  bool _loaded = false;
  bool _enabled = false;
  NotificationReaderStatus _status = NotificationReaderStatus.unavailable;
  List<WatchedApp> _apps = const [];
  List<NotificationMask> _masks = const [];

  bool get loaded => _loaded;

  /// Switched on in the app.
  bool get enabled => _enabled;

  /// What Android says (access granted, component on).
  NotificationReaderStatus get status => _status;
  List<WatchedApp> get apps => _apps;

  WatchedApp? appByPackage(String package) {
    for (final a in _apps) {
      if (a.package == package) return a;
    }
    return null;
  }

  /// [package]'s masks in their order.
  List<NotificationMask> masksOf(String package) => [
    for (final m in _masks)
      if (m.package == package) m,
  ]..sort((a, b) => a.position.compareTo(b.position));

  /// Reads the switch and the rules, makes Android match them, and takes what
  /// waits. Also starts listening for new captures and for the app coming
  /// back to the foreground.
  Future<void> start() async {
    if (!_started) {
      _started = true;
      WidgetsBinding.instance.addObserver(this);
      _subscription = _reader.changes.listen((_) => unawaited(importNow()));
    }
    await load();
    await importNow();
  }

  Future<void> load() async {
    try {
      _enabled = await _settings.get(settingKey) == 'on';
      _apps = await _rules.loadApps();
      _masks = await _rules.loadMasks();
    } catch (e) {
      if (e is! SecretStoreException && e is! DatabaseOpenException) rethrow;
      // The database cannot be read: change nothing on the Android side.
      _loaded = true;
      _notify();
      return;
    }
    await _pushToAndroid();
    _status = await _reader.status();
    _loaded = true;
    _notify();
  }

  Future<void> refreshStatus() async {
    _status = await _reader.status();
    _notify();
  }

  /// Switching on enables the listener (the user still has to allow access in
  /// Android). Switching off takes what waits first, then disables the
  /// listener (which removes any capture left).
  Future<void> setEnabled(bool on) async {
    if (on) {
      await _settings.set(settingKey, 'on');
      _enabled = true;
      await _pushToAndroid();
      _log.log(LogEvent.notificationReaderEnabled);
    } else {
      await importNow();
      await _settings.set(settingKey, null);
      _enabled = false;
      await _pushToAndroid();
      _log.log(LogEvent.notificationReaderDisabled);
    }
    _status = await _reader.status();
    _notify();
  }

  Future<void> openAccessSettings() => _reader.openAccessSettings();
  Future<void> openAppInfo() => _reader.openAppInfo();
  Future<List<InstalledApp>> installedApps() => _reader.listApps();

  Future<void> addApp(InstalledApp app) =>
      _rules.addApp(app.package, app.label);
  Future<void> removeApp(String package) => _rules.removeApp(package);
  Future<void> setReminderDrafts(String package, bool on) =>
      _rules.setReminderDrafts(package, on);
  Future<String> createMask(String package, NotificationMaskDraft draft) =>
      _rules.createMask(package, draft);
  Future<bool> updateMask(String id, NotificationMaskDraft draft) =>
      _rules.updateMask(id, draft);
  Future<void> deleteMask(String id) => _rules.deleteMask(id);

  /// Takes the waiting captures and makes drafts of them. Returns how many
  /// drafts were added. Runs once at a time; a call during a run makes one
  /// more run afterwards.
  Future<int> importNow() {
    final running = _importing;
    if (running != null) {
      _importAgain = true;
      return running;
    }
    return _importing = _importLoop();
  }

  Future<int> _importLoop() async {
    var total = 0;
    try {
      do {
        _importAgain = false;
        total += await _importOnce();
      } while (_importAgain && !_disposed);
    } finally {
      _importing = null;
    }
    return total;
  }

  Future<int> _importOnce() async {
    final dropped = await _reader.takeDroppedCount();
    if (dropped > 0) {
      _log.log(LogEvent.notificationCapturesDropped, count: dropped);
    }
    if (!_enabled) return 0;
    final captures = await _reader.takeCaptures();
    if (captures.isEmpty) return 0;
    final int added;
    try {
      // The rules as they are now (the user may have just changed a mask).
      _apps = await _rules.loadApps();
      _masks = await _rules.loadMasks();
      final drafts = draftsFromCaptures(
        captures,
        apps: _apps,
        masks: _masks,
        currencyOfAccount: currencyOfAccount,
        familyCurrency: familyCurrency(),
      );
      added = await _drafts.addCaptured(drafts);
    } catch (e, s) {
      // Not in the database: keep the files for the next try. Only the type
      // is logged.
      _log.log(LogEvent.uiError, error: e, stack: s);
      return 0;
    }
    // In the database (or deliberately skipped): now the files can go.
    await _reader.deleteCaptures([for (final c in captures) c.id]);
    _log.log(LogEvent.notificationCapturesImported, count: added);
    return added;
  }

  Future<void> _pushToAndroid() async {
    await _reader.setWatched(
      _enabled ? [for (final a in _apps) a.package] : const [],
    );
    final status = await _reader.status();
    if (status.enabled != _enabled) await _reader.setEnabled(_enabled);
  }

  void _rulesChanged() => unawaited(load());

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(refreshStatus());
      unawaited(importNow());
    }
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _rules.removeListener(_rulesChanged);
    if (_started) WidgetsBinding.instance.removeObserver(this);
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}

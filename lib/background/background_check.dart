import '../data/repo/background_repository.dart';
import '../data/repo/entries_repository.dart';
import '../domain/background_alert.dart';
import '../security/safe_logger.dart';
import 'alert_notifier.dart';

/// How a background check ended. Only for tests and for the log.
enum BackgroundOutcome {
  /// The user's switch is off. Nothing was done.
  disabled,

  /// The app is sending right now. The check stayed away from the queue.
  appBusy,

  /// Nothing waits and nothing needs attention. No request was made.
  nothingToDo,

  /// The check ran (it sent what it could and looked at the result).
  checked,

  /// Something went wrong that the check could not handle. Entries are safe.
  failed,
}

/// What a send attempt found out, as far as the notification rules care.
class SendAttemptResult {
  const SendAttemptResult({this.keyProblem = false});

  /// The server refused the key, or the address belongs to another family.
  final bool keyProblem;
}

/// The background check of issue #17: send what waits (the same code as the app
/// uses), then warn the user only if something needs them, without repeating
/// the warning (see [decideAlert]).
///
/// Everything outside this file is passed in, so the whole thing runs in tests
/// with fakes. It never throws: the entries are in the database whatever
/// happens here.
class BackgroundCheck {
  BackgroundCheck({
    required this._settings,
    required this._entries,
    required this._sendWaiting,
    required this._notifier,
    DateTime Function()? clock,
    SafeLogger? logger,
  }) : _clock = clock ?? DateTime.now,
       _log = logger ?? SafeLogger.instance;

  final BackgroundRepository _settings;
  final EntriesRepository _entries;
  final Future<SendAttemptResult> Function() _sendWaiting;
  final AlertNotifier _notifier;
  final DateTime Function() _clock;
  final SafeLogger _log;

  Future<BackgroundOutcome> run() async {
    try {
      return await _run();
    } catch (e, s) {
      // Only the type of the error is logged.
      _log.log(LogEvent.backgroundCheckDone, error: e, stack: s);
      return BackgroundOutcome.failed;
    }
  }

  Future<BackgroundOutcome> _run() async {
    if (!await _settings.enabled()) {
      _log.log(LogEvent.backgroundCheckSkipped, count: 0);
      return BackgroundOutcome.disabled;
    }
    _log.log(LogEvent.backgroundCheckStart);

    var facts = WaitingFacts.from(await _entries.loadNotSynced(), _clock());
    if (facts.sendingNow) {
      // The app is sending right now: two senders at once could mark each
      // other's requests as "unclear" (plan 6.4). Try again next time.
      _log.log(LogEvent.backgroundCheckSkipped, count: 1);
      return BackgroundOutcome.appBusy;
    }

    var keyProblem = false;
    if (facts.pending > 0) {
      final result = await _sendWaiting();
      keyProblem = result.keyProblem;
      facts = WaitingFacts.from(await _entries.loadNotSynced(), _clock());
    }

    await _warn(facts, keyProblem);
    _log.log(LogEvent.backgroundCheckDone, count: facts.pending);
    return facts.nothingToReport && !keyProblem
        ? BackgroundOutcome.nothingToDo
        : BackgroundOutcome.checked;
  }

  Future<void> _warn(WaitingFacts facts, bool keyProblem) async {
    final now = _clock();
    final decision = decideAlert(
      facts: facts,
      keyProblem: keyProblem,
      now: now,
      lastShown: await _settings.lastAlert(),
    );
    switch (decision) {
      case ShowAlert(:final reason):
        // Show first, then remember: if showing fails (for example the user
        // blocked notifications), nothing is remembered and the next check
        // tries again.
        await _notifier.show(reason);
        await _settings.rememberAlert(reason, now);
        _log.log(LogEvent.backgroundAlertShown);
      case ClearAlert():
        if (await _settings.lastAlert() != null) {
          await _notifier.clear();
          await _settings.forgetAlert();
          _log.log(LogEvent.backgroundAlertCleared);
        }
      case KeepAlert():
        break;
    }
  }
}

import 'entry.dart';

/// Why the background check wants to warn the user (issue #17, decision Q24).
/// The notification text depends only on this code, never on the entries
/// (no amounts, names or addresses: CLAUDE.md "Logging and privacy").
enum BackgroundAlertReason {
  /// An entry is `needs_attention` (the user has to decide something).
  needsAttention,

  /// The server refused the key, or the address belongs to another family:
  /// nothing can be sent until the user fixes it in the app.
  keyProblem,

  /// Entries have been waiting for more than [BackgroundRules.waitingLimit],
  /// for any reason (also "no network").
  waitingLong;

  static BackgroundAlertReason? fromName(String? name) {
    for (final reason in values) {
      if (reason.name == name) return reason;
    }
    return null;
  }
}

/// The numbers of the "no spam" rules, in one place.
class BackgroundRules {
  const BackgroundRules._();

  /// "Waited long": the owner's wish in issue #17 ("about 24 hours").
  static const Duration waitingLimit = Duration(hours: 24);

  /// The same warning is shown again at most this often.
  static const Duration reminderEvery = Duration(hours: 24);

  /// How often Android is asked to run the check. It runs at the system's
  /// discretion, so this is a wish, not a promise.
  static const Duration checkEvery = Duration(hours: 3);

  /// A request that left the phone less than this long ago means the app is
  /// sending right now: the background check then leaves the queue alone.
  static const Duration sendInProgress = Duration(minutes: 2);
}

/// What the check sees about the waiting entries. Built from the entries only,
/// so it holds no content.
class WaitingFacts {
  const WaitingFacts({
    required this.pending,
    required this.needsAttention,
    this.oldestWaitingSince,
    this.sendingNow = false,
  });

  /// Entries that still have to go to the server (create, change, delete).
  final int pending;

  /// Entries the user has to look at.
  final int needsAttention;

  /// When the oldest entry that waits for the server started waiting.
  final DateTime? oldestWaitingSince;

  /// A request left the phone a moment ago (the app is probably sending).
  final bool sendingNow;

  bool get nothingToReport => pending == 0 && needsAttention == 0;

  /// [entries] are the entries the server does not have in their final form
  /// ([EntriesRepository.loadNotSynced]).
  factory WaitingFacts.from(
    Iterable<Entry> entries,
    DateTime now, {
    Duration sendInProgress = BackgroundRules.sendInProgress,
  }) {
    var pending = 0;
    var attention = 0;
    DateTime? oldest;
    var sending = false;
    for (final e in entries) {
      if (e.syncState == SyncState.needsAttention) {
        attention++;
      } else if (e.syncState != SyncState.synced) {
        pending++;
        final since = e.unsyncedSince ?? e.createdAt;
        if (oldest == null || since.isBefore(oldest)) oldest = since;
      }
      final last = e.lastAttemptAt;
      if (e.attempt == SendAttempt.inFlight &&
          last != null &&
          now.difference(last).abs() < sendInProgress) {
        sending = true;
      }
    }
    return WaitingFacts(
      pending: pending,
      needsAttention: attention,
      oldestWaitingSince: oldest,
      sendingNow: sending,
    );
  }
}

/// A warning that was shown, remembered so it is not repeated (issue #17: the
/// no-network and key-rejected cases must not spam).
class ShownAlert {
  const ShownAlert(this.reason, this.at);

  final BackgroundAlertReason reason;
  final DateTime at;
}

/// What to do about the notification after a check.
sealed class AlertDecision {
  const AlertDecision();
}

/// Show (or replace) the notification for [reason].
class ShowAlert extends AlertDecision {
  const ShowAlert(this.reason);
  final BackgroundAlertReason reason;
}

/// Something to report, but it was reported lately: leave the notification as
/// it is.
class KeepAlert extends AlertDecision {
  const KeepAlert();
}

/// Nothing to report any more: remove the notification and forget the last
/// warning, so a new problem is reported at once.
class ClearAlert extends AlertDecision {
  const ClearAlert();
}

/// The rules of issue #17 in one pure function.
///
/// - [keyProblem]: the check could not send because the key was refused or the
///   address is another family. Only that counts as "the sync failed": "no
///   network", "busy" and "server error" are not for the owner to fix, so they
///   are only reported when entries have waited a long time.
/// - One warning, the most important reason: needs attention, then key
///   problem, then waiting long.
/// - The same reason is not shown again within
///   [BackgroundRules.reminderEvery]; another reason is shown at once.
AlertDecision decideAlert({
  required WaitingFacts facts,
  required bool keyProblem,
  required DateTime now,
  ShownAlert? lastShown,
}) {
  BackgroundAlertReason? reason;
  if (facts.needsAttention > 0) {
    reason = BackgroundAlertReason.needsAttention;
  } else if (facts.pending > 0 && keyProblem) {
    reason = BackgroundAlertReason.keyProblem;
  } else if (facts.pending > 0) {
    final since = facts.oldestWaitingSince;
    if (since != null && now.difference(since) > BackgroundRules.waitingLimit) {
      reason = BackgroundAlertReason.waitingLong;
    }
  }
  if (reason == null) return const ClearAlert();
  final last = lastShown;
  if (last != null &&
      last.reason == reason &&
      now.difference(last.at) < BackgroundRules.reminderEvery) {
    return const KeepAlert();
  }
  return ShowAlert(reason);
}

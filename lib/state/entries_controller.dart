import 'package:flutter/foundation.dart';

import '../data/db/database_holder.dart';
import '../data/db/database_opener.dart';
import '../data/db/app_database.dart' show BudgetLineRow;
import '../data/repo/budgets_repository.dart';
import '../data/repo/categories_repository.dart';
import '../data/repo/entries_repository.dart';
import '../data/repo/family_settings_repository.dart';
import '../domain/category.dart';
import '../domain/date_period.dart';
import '../domain/entry.dart';
import '../domain/transfer.dart';
import '../security/safe_logger.dart';
import '../security/secret_store.dart';
import 'sync_controller.dart';

/// How a send ended, in the words the screen uses. Every value except
/// [sent] leaves the entry saved on the phone.
enum SendResult {
  /// The server has the entry.
  sent,

  /// Saved on the phone; nothing more is known (for example another send of
  /// the same entry was already running).
  saved,

  /// The server could not be reached. Nothing was sent.
  offline,

  /// No key, a key that no longer works, or a key that may not write.
  keyProblem,

  /// The address answers with a different Sure family than before.
  wrongFamily,

  /// The server asked us to wait (hosted Sure only).
  serverBusy,

  /// The server answered with something unusable. Nothing was created.
  serverProblem,

  /// HTTP 5xx on a create. Plan 6.3: often the account is not shared with
  /// full control. The entry may or may not have been created.
  serverError,

  /// No answer: the entry may or may not have arrived.
  uncertain,

  /// Sure rejected the entry (HTTP 422). See [SendReport.code].
  refused,

  /// The server has the entry, but not the way it was typed.
  differs,

  /// The account or the category of the entry no longer exists on the server,
  /// so the entry is not sent (plan 6.2 step 3).
  gone,

  /// The entry was also changed or deleted in the web app, so nothing was sent
  /// (plan 7). The user decides.
  conflict,
}

class SendReport {
  const SendReport(this.result, {this.code});

  final SendResult result;

  /// Sure's short error code for [SendResult.refused] (for example
  /// `validation_failed`). Safe to show; never holds content.
  final String? code;

  bool get isSent => result == SendResult.sent;
}

/// What [EntriesController.save] hands back: the entry is already in the
/// database; [sending] completes when the send attempt is over.
class SavedEntry {
  const SavedEntry(this.localId, this.sending);

  final String localId;

  /// Never throws.
  final Future<SendReport> sending;
}

/// What [EntriesController.saveEdit] hands back: whether the change is on the
/// phone, and (when it is) how the send ended.
class EditResult {
  const EditResult(this.outcome, this.sending);

  final EditOutcome outcome;

  /// Completes when the send attempt is over. Never throws.
  final Future<SendReport> sending;

  bool get saved => outcome == EditOutcome.saved;
}

/// What [EntriesController.delete] hands back.
class DeleteResult {
  const DeleteResult(this.outcome, this.sending);

  final DeleteOutcome outcome;

  /// Completes when the send attempt is over. Never throws. The entry is gone
  /// everywhere when [sentEntryIsGone] says so for the id.
  final Future<DeleteReport> sending;
}

/// How a delete ended, in the words of the message after it.
enum DeleteReport {
  /// Gone on the server too.
  done,

  /// Waiting for the server (offline, busy, key problem).
  waiting,

  /// The server has the entry in another form: the user has to decide.
  needsDecision,

  /// Something else went wrong; see the waiting screen.
  problem,
}

/// What is left of a category's budget (issue #18).
class BudgetLeft {
  const BudgetLeft({
    required this.categoryName,
    required this.cents,
    required this.currency,
  });

  /// The category the budget line belongs to.
  final String categoryName;

  /// Negative when over budget.
  final int cents;
  final String currency;
}

/// What the entry form, the home screen and the waiting screen show about
/// entries and categories. Reads only the local database (plan 3.1). Sending is
/// done by [SyncController].
class EntriesController extends ChangeNotifier {
  EntriesController(
    this._entries,
    this._categories,
    this._family,
    this._holder,
    this._sync, {
    this._budgets,
    SafeLogger? logger,
    DateTime Function()? clock,
  }) : _log = logger ?? SafeLogger.instance,
       _clock = clock ?? DateTime.now {
    _budgets?.addListener(load);
    _entries.addListener(load);
    _categories.addListener(load);
    _family.addListener(load);
    _holder.addListener(load);
  }

  final EntriesRepository _entries;
  final CategoriesRepository _categories;
  final FamilySettingsRepository _family;
  final DatabaseHolder _holder;
  final SyncController _sync;

  /// Issue #18. Null where the feature is off.
  final BudgetsRepository? _budgets;
  List<BudgetLineRow> _budgetLines = const [];
  final SafeLogger _log;
  final DateTime Function() _clock;

  bool _loaded = false;
  Future<void>? _running;
  bool _again = false;
  bool _disposed = false;

  List<EntryCategory> _categoryList = const [];
  Map<String, String> _categoryLabels = const {};
  Map<String, String> _categoryNames = const {};
  Map<String, EntryCategory> _categoryById = const {};
  List<Entry> _notSynced = const [];
  List<Entry> _history = const [];
  List<ListItem> _notSyncedItems = const [];
  List<ListItem> _historyItems = const [];

  /// Every half the phone has of the transfers in the two lists above, by group
  /// id: the partner of a half may be on the server already and so in neither.
  Map<String, List<Entry>> _halvesByGroup = const {};
  DatePeriod? _period;

  /// The first day of the oldest month the phone keeps (issue #70), or null
  /// before the first download. Stored, so the history keeps its older months
  /// across sessions.
  String? _keptFrom;
  Map<String, int> _waitingByAccount = const {};
  String? _lastUsedAccountId;
  String _dateFormat = '%Y-%m-%d';

  /// False until the first read of the database has finished.
  bool get loaded => _loaded;

  /// Categories the user may pick: everything the server still lists, as a
  /// plain list sorted by name (children under their parent).
  List<EntryCategory> get categories => _categoryList;

  /// The phone's clock, for "unsynced for …" (tests set their own).
  DateTime now() => _clock();

  /// Entries that the server does not have yet (waiting, unclear or in
  /// trouble), oldest first.
  List<Entry> get notSynced => _notSynced;

  /// How many of them there are. A transfer (two entries) counts once.
  int get notSyncedCount => _unitCount(_notSynced);

  /// [notSynced] with the two halves of a transfer in one line (also when one
  /// half is already on the server and only the other one waits).
  List<ListItem> get notSyncedItems => _notSyncedItems;

  /// [history] with the two halves of a transfer in one line.
  List<ListItem> get historyItems => _historyItems;

  /// What the user counts: an entry, or a whole transfer.
  static int _unitCount(Iterable<Entry> entries) => {
    for (final e in entries)
      e.isTransferHalf ? 'transfer-${e.transferGroupId}' : e.localId,
  }.length;

  /// The transfer [groupId] as far as the screens know it (history, waiting
  /// list), or null.
  Transfer? findTransfer(String? groupId) {
    if (groupId == null) return null;
    final halves = <Entry>[
      ...?_halvesByGroup[groupId],
      for (final e in [..._history, ..._notSynced])
        if (e.transferGroupId == groupId &&
            !(_halvesByGroup[groupId]?.any((h) => h.localId == e.localId) ??
                false))
          e,
    ];
    return halves.isEmpty ? null : transferOf(groupId, halves);
  }

  /// The other half of the transfer [entry] belongs to, or null.
  Entry? partnerOf(Entry entry) =>
      findTransfer(entry.transferGroupId)?.halves
          .where((h) => h.localId != entry.localId)
          .firstOrNull;

  /// The entries of the current period, newest first, and every entry that is
  /// not on the server in its final form (plan 13, screen 7). Entries that are
  /// about to be deleted are not in it.
  List<Entry> get history => _history;

  /// The newest entries dated up to today, of any month, newest first (issue
  /// #88): the home screen picks the last ones of the accounts it lists.
  List<ListItem> get recentItems => _recentItems;
  List<ListItem> _recentItems = const [];

  /// The family's current "month" (plan 6.2 step 5). Budgets use it.
  DatePeriod get period => _period ?? currentPeriod(_clock(), 1);

  /// The calendar month the history starts from (issue #88: calendar months,
  /// whatever day the family's month starts on). "This month" and "Last
  /// month" in the filters are this month and the one before.
  DatePeriod get historyMonth => _historyMonth ?? calendarMonth(_clock());
  DatePeriod? _historyMonth;

  /// The most months "Load older" goes back (issue #19): a safety stop for the
  /// request budget.
  static const int maxOlderMonths = 24;

  /// How many older months are shown now.
  int get olderMonths {
    final start = historyPeriod.start;
    var month = historyMonth;
    var count = 0;
    // The safety stop only matters for a date that is not a period start.
    while (month.start.compareTo(start) > 0 && count < 1000) {
      month = calendarMonthBefore(month.start);
      count++;
    }
    return count;
  }

  /// The range the history shows: the current period, and the older months
  /// the phone keeps (earlier current months, and the months loaded with "Load
  /// older").
  DatePeriod get historyPeriod {
    return historyPeriodFor(historyMonth);
  }

  bool get canLoadOlder => olderMonths < maxOlderMonths;

  /// "Load older": one more month before the oldest one shown (decision of
  /// issue #19: one month per tap, view-only). Reads the server, so the
  /// result says how it went; on anything but [OlderResult.loaded] and
  /// [OlderResult.empty] nothing changes.
  Future<OlderResult> loadOlder() async {
    if (!canLoadOlder) return OlderResult.problem;
    // The days before the oldest one shown, back to the 1st of their month.
    final month = calendarMonthBefore(historyPeriod.start);
    final result = await _sync.loadOlderMonth(month);
    // The download stored the new start of the history (issue #70).
    if (result == OlderResult.loaded || result == OlderResult.empty) {
      await load();
    }
    return result;
  }

  /// An entry the screens already know, by its local id: from the history, else
  /// from the entries that are not synced (an entry about to be deleted is only
  /// in that list).
  Entry? findEntry(String? localId) {
    if (localId == null) return null;
    for (final e in _history) {
      if (e.localId == localId) return e;
    }
    for (final e in _notSynced) {
      if (e.localId == localId) return e;
    }
    return null;
  }

  /// Pull down on the history: the same as on the home screen (check, send,
  /// download the month).
  Future<void> refresh() => _sync.refresh();

  /// Entries that are waiting to be sent (they will go by themselves).
  int get waitingCount => _unitCount(_notSynced.where((e) => e.isWaiting));

  /// Entries that stopped with a problem and wait for the user (rule 6).
  int get needsAttentionCount =>
      _unitCount(_notSynced.where((e) => e.needsAttention));

  /// When the oldest entry that the server does not have was saved or changed
  /// (plan 13, screen 3: "unsynced for 2 h 14 min").
  DateTime? get oldestUnsyncedSince {
    DateTime? oldest;
    for (final e in _notSynced) {
      final since = e.unsyncedSince ?? e.createdAt;
      if (oldest == null || since.isBefore(oldest)) oldest = since;
    }
    return oldest;
  }

  /// True when something about the waiting entries went wrong: an entry needs
  /// the user, or the last try of a waiting entry did not work. Drives the red
  /// banner (decision Q5).
  bool get hasSendProblem =>
      _notSynced.any((e) => e.needsAttention || e.lastError != null);

  /// The effect on one account of entries that are only on this phone, in minor
  /// units with the sign (decision Q18). Zero when nothing is waiting.
  int waitingCentsFor(String accountId) => _waitingByAccount[accountId] ?? 0;

  /// How many entries wait for one account.
  int waitingCountFor(String accountId) => _notSynced
      .where((e) => e.accountId == accountId && e.serverId == null)
      .length;

  /// What is left of the budget for [categoryId] in [currency] for an entry
  /// dated [date] (issue #18), or null when nothing is known: no budget line
  /// (a subcategory without a line of its own uses its parent's), another
  /// currency, or a date outside the family's current month.
  ///
  /// The server's number does not know entries that only wait on this phone, so
  /// those (expenses of the same budget line in the same month) are taken off.
  /// [excludeLocalId] is the entry being edited, so it is not counted twice.
  BudgetLeft? budgetLeft(
    String? categoryId,
    String currency,
    String date, {
    String? excludeLocalId,
  }) {
    if (categoryId == null || !period.contains(date)) return null;
    final byCategory = {for (final l in _budgetLines) l.categoryId: l};
    final parentId = _categoryById[categoryId]?.parentId;
    final line = byCategory[categoryId] ?? byCategory[parentId];
    if (line == null || line.currency != currency) return null;
    // The ids that share this line: the category itself or, for a line of the
    // parent, the parent and every category below it.
    bool onLine(String? id) =>
        id != null &&
        (id == line.categoryId ||
            _categoryById[id]?.parentId == line.categoryId);
    var cents = line.availableCents;
    for (final e in _notSynced) {
      if (e.localId == excludeLocalId ||
          e.serverId != null ||
          e.syncState != SyncState.pendingCreate ||
          e.isCredit ||
          e.currency != currency ||
          !period.contains(e.date) ||
          !onLine(e.categoryId)) {
        continue;
      }
      cents -= e.amountCents;
    }
    return BudgetLeft(
      categoryName: _categoryNames[line.categoryId] ?? '',
      cents: cents,
      currency: currency,
    );
  }

  /// A category's label (also one the server stopped listing), or null if the
  /// phone does not know it.
  String? categoryLabel(String? id) => id == null ? null : _categoryLabels[id];

  /// A category with its colour and icon (also one the server stopped
  /// listing), or null if the phone does not know it.
  EntryCategory? categoryById(String? id) =>
      id == null ? null : _categoryById[id];

  /// A category's plain name without its parent (what an entry without a note
  /// is called, plan 5.3), also one the server stopped listing, or null.
  String? categoryPlainName(String? id) =>
      id == null ? null : _categoryNames[id];

  /// The account of the last saved entry. The form starts with it.
  String? get lastUsedAccountId => _lastUsedAccountId;

  /// The family's date format in Sure's `strftime` spelling, for example
  /// `%d.%m.%Y`.
  String get dateFormat => _dateFormat;

  /// [historyPeriod] for a given current [historyMonth] (the getter reads the
  /// one stored by the last load).
  DatePeriod historyPeriodFor(DatePeriod current) =>
      _historyRange(current, _keptFrom);

  static DatePeriod _historyRange(DatePeriod current, String? keptFrom) {
    final start = keptFrom != null && keptFrom.compareTo(current.start) < 0
        ? keptFrom
        : current.start;
    return DatePeriod(start, current.end);
  }

  /// Reads the database again. A call while a read is running makes that read
  /// run once more, and the returned future completes when the last one is
  /// done, so `await load()` always means "up to date".
  Future<void> load() {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _loadLoop();
  }

  Future<void> _loadLoop() async {
    try {
      do {
        _again = false;
        await _loadOnce();
      } while (_again && !_disposed);
    } finally {
      _running = null;
    }
  }

  Future<void> _loadOnce() async {
    try {
      final all = await _categories.loadAll();
      final notSynced = await _entries.loadNotSynced();
      final byAccount = await _entries.waitingCentsByAccount();
      final last = await _entries.lastUsedAccountId();
      final family = await _family.load();
      final period = currentPeriod(_clock(), family?.monthStartDay ?? 1);
      final budgetLines =
          await _budgets?.loadFor(period.start) ?? const <BudgetLineRow>[];
      // Issue #88: the home screen's recent entries, not limited to a month.
      final recent = await _entries.loadRecent(isoDate(_clock()));
      final keptFrom = await _entries.historyKeptFrom();
      final historyMonth = calendarMonth(_clock());
      final history = await _entries.loadHistory(
        _historyRange(historyMonth, keptFrom),
      );
      final halves = await _entries.loadTransferHalves({
        for (final e in [...notSynced, ...history, ...recent])
          if (e.isTransferHalf) e.transferGroupId!,
      });
      if (_disposed) return;
      _categoryList = [
        for (final c in all)
          if (!c.isGone) c,
      ];
      _categoryLabels = {for (final c in all) c.id: c.label};
      _categoryNames = {for (final c in all) c.id: c.name};
      _categoryById = {for (final c in all) c.id: c};
      _budgetLines = budgetLines;
      _notSynced = notSynced;
      _history = history;
      _halvesByGroup = halves;
      _notSyncedItems = groupTransfers(notSynced, halvesOf: halves);
      _historyItems = groupTransfers(history, halvesOf: halves);
      _recentItems = groupTransfers(recent, halvesOf: halves);
      _period = period;
      _historyMonth = historyMonth;
      _keptFrom = keptFrom;
      _waitingByAccount = byAccount;
      _lastUsedAccountId = last;
      _dateFormat = family?.dateFormat ?? '%Y-%m-%d';
    } catch (e) {
      // A storage failure is reported by the connection controller. The values
      // stay as they were.
      if (e is! SecretStoreException && e is! DatabaseOpenException) rethrow;
    }
    _loaded = true;
    if (!_disposed) notifyListeners();
  }

  /// Saves [draft] in the database, then (without waiting) sends what is
  /// waiting. The returned future completes after the database write, so the
  /// screen may say "Saved" as soon as it returns (plan 6.4 rule 1).
  /// [SavedEntry.sending] reports how the send went.
  ///
  /// With [removeDraftId] the draft the entry was finished from is deleted in
  /// the same database transaction (decision Q25).
  Future<SavedEntry> save(EntryDraft draft, {String? removeDraftId}) async {
    final entry = await _entries.createLocal(
      draft,
      removeDraftId: removeDraftId,
    );
    _log.log(LogEvent.entrySaved, count: 1);
    return SavedEntry(entry.localId, _send(entry.localId));
  }

  /// Saves an entry split between accounts (issue #58): two or more ordinary
  /// entries, in one database write. Like [save]: the returned future completes
  /// after the database write; [SavedEntry.sending] completes when the one send
  /// attempt for all of them is over and reports the first entry that is not on
  /// the server, or "sent" when all are.
  Future<SavedEntry> saveSplit(
    List<EntryDraft> drafts, {
    String? removeDraftId,
  }) async {
    final entries = await _entries.createSplitLocal(
      drafts,
      removeDraftId: removeDraftId,
    );
    _log.log(LogEvent.entrySaved, count: entries.length);
    return SavedEntry(
      entries.first.localId,
      _sendAll([for (final e in entries) e.localId]),
    );
  }

  Future<SendReport> _sendAll(List<String> localIds) async {
    try {
      await _sync.syncNow();
      SendReport? worst;
      for (final id in localIds) {
        final report = reportFor(await _entries.byId(id));
        if (!report.isSent) worst ??= report;
      }
      return worst ?? const SendReport(SendResult.sent);
    } catch (e, s) {
      _log.log(LogEvent.uiError, error: e, stack: s);
      return const SendReport(SendResult.saved);
    }
  }

  /// Saves a transfer (its two halves) in the database, then sends what waits.
  /// Like [save]: the returned future completes after the database write.
  Future<SavedEntry> saveTransfer(
    TransferDraft draft, {
    String? removeDraftId,
  }) async {
    final transfer = await _entries.createTransferLocal(
      draft,
      removeDraftId: removeDraftId,
    );
    _log.log(LogEvent.entrySaved, count: 1);
    return SavedEntry(transfer.groupId, _sendTransfer(transfer.groupId));
  }

  /// Saves the change of a transfer (both halves together, plan 6.5), then
  /// sends what waits.
  Future<EditResult> saveTransferEdit(
    String groupId,
    TransferDraft draft,
  ) async {
    final outcome = await _entries.updateTransferLocal(groupId, draft);
    if (outcome != EditOutcome.saved) {
      return EditResult(
        outcome,
        Future.value(const SendReport(SendResult.saved)),
      );
    }
    _log.log(LogEvent.entrySaved, count: 1);
    return EditResult(outcome, _sendTransfer(groupId));
  }

  Future<SendReport> _sendTransfer(String groupId) async {
    try {
      await _sync.syncNow();
      final transfer = await _entries.loadTransfer(groupId);
      return reportFor(transfer?.focus);
    } catch (e, s) {
      _log.log(LogEvent.uiError, error: e, stack: s);
      return const SendReport(SendResult.saved);
    }
  }

  Future<SendReport> _send(String localId) async {
    try {
      await _sync.syncNow();
      return reportFor(await _entries.byId(localId));
    } catch (e, s) {
      // The entry is saved. Whatever went wrong while sending is not allowed to
      // reach the screen as an unhandled error. Only the type is logged.
      _log.log(LogEvent.uiError, error: e, stack: s);
      return const SendReport(SendResult.saved);
    }
  }

  /// Saves the change of an entry on the phone (plan 6.5), then, without
  /// waiting, sends what waits. The returned future completes after the
  /// database write, so the screen may say "Saved" as soon as it returns.
  Future<EditResult> saveEdit(String localId, EntryDraft draft) async {
    final outcome = await _entries.updateLocal(localId, draft);
    if (outcome != EditOutcome.saved) {
      return EditResult(
        outcome,
        Future.value(const SendReport(SendResult.saved)),
      );
    }
    _log.log(LogEvent.entrySaved, count: 1);
    return EditResult(outcome, _send(localId));
  }

  /// Deletes an entry (the screen has asked "sure?" before). An entry that
  /// never reached the server is simply gone; any other is deleted on the
  /// phone at once and on the server as soon as that can be done (plan 6.5).
  ///
  /// Deleting one half of a transfer deletes the whole transfer (plan 6.5).
  Future<DeleteResult> delete(String localId) async {
    final entry = await _entries.byId(localId);
    final group = entry?.isTransferHalf ?? false
        ? entry!.transferGroupId
        : null;
    final outcome = group != null
        ? await _entries.requestDeleteTransfer(group)
        : await _entries.requestDelete(localId);
    switch (outcome) {
      case DeleteOutcome.removedLocally:
        _log.log(LogEvent.entryDeleted, count: 1);
        return DeleteResult(outcome, Future.value(DeleteReport.done));
      case DeleteOutcome.notAllowed:
        return DeleteResult(outcome, Future.value(DeleteReport.problem));
      case DeleteOutcome.queued:
        return DeleteResult(outcome, _sendDelete(localId, group));
    }
  }

  Future<DeleteReport> _sendDelete(String localId, String? groupId) async {
    try {
      await _sync.syncNow();
      final left = groupId != null
          ? (await _entries.loadTransfer(groupId))?.halves.toList() ??
                const <Entry>[]
          : [?await _entries.byId(localId)];
      if (left.isEmpty) return DeleteReport.done;
      if (left.any(
        (e) => e.needsAttention && EntryError.needsResolving(e.lastError),
      )) {
        return DeleteReport.needsDecision;
      }
      if (left.any((e) => e.needsAttention)) return DeleteReport.problem;
      return DeleteReport.waiting;
    } catch (e, s) {
      _log.log(LogEvent.uiError, error: e, stack: s);
      return DeleteReport.waiting;
    }
  }

  /// "Keep server version" on the resolve screen.
  Future<bool> keepServerVersion(String localId) async {
    final done = await _entries.keepServerVersion(localId);
    if (done) _log.log(LogEvent.entryResolved, count: 1);
    return done;
  }

  /// "Keep phone version" on the resolve screen: it goes up as a normal change.
  Future<bool> keepPhoneVersion(String localId) async {
    final done = await _entries.keepPhoneVersion(localId);
    if (done) {
      _log.log(LogEvent.entryResolved, count: 1);
      await _sync.syncNow();
    }
    return done;
  }

  /// "Re-create it" after the entry was deleted in the web app.
  Future<bool> recreate(String localId) async {
    final done = await _entries.recreate(localId);
    if (done) {
      _log.log(LogEvent.entryResolved, count: 1);
      await _sync.syncNow();
    }
    return done;
  }

  /// "Remove the missing tags": the tags the server dropped leave the entry and
  /// it is sent.
  Future<bool> removeTags(String localId, Set<String> goneIds) async {
    final done = await _entries.removeTags(localId, goneIds);
    if (done) {
      _log.log(LogEvent.entryResolved, count: 1);
      await _sync.syncNow();
    }
    return done;
  }

  /// "Use this merchant" / "Send without a merchant" after the entry's merchant
  /// is gone or was refused. [merchantId] null means none (only for an entry
  /// that the server does not have).
  Future<bool> replaceMerchant(String localId, String? merchantId) async {
    final done = await _entries.replaceMerchant(localId, merchantId);
    if (done) {
      _log.log(LogEvent.entryResolved, count: 1);
      await _sync.syncNow();
    }
    return done;
  }

  /// "Discard" after the entry was deleted in the web app.
  Future<bool> discard(String localId) async {
    final done = await _entries.discard(localId);
    if (done) _log.log(LogEvent.entryResolved, count: 1);
    return done;
  }

  /// Sends the waiting entries now (the "Try again now" button).
  Future<void> syncNow() => _sync.syncNow();

  /// The user asks to try an entry again that stopped with a problem (for
  /// example after fixing the account's sharing in Sure). Then everything that
  /// waits is sent.
  Future<void> retryProblem(String localId) async {
    if (await _entries.retryProblem(localId)) {
      _log.log(LogEvent.entryRetried, count: 1);
    }
    await _sync.syncNow();
  }

  /// What happened to an entry, in the words of the form's message. Built from
  /// what is stored on the entry, so it is the same however the send was
  /// started.
  static SendReport reportFor(Entry? entry) {
    if (entry == null) return const SendReport(SendResult.saved);
    final code = entry.lastError;
    switch (entry.syncState) {
      case SyncState.synced:
        return const SendReport(SendResult.sent);
      case SyncState.needsAttention:
        switch (code) {
          case EntryError.differsFromServer:
            return const SendReport(SendResult.differs);
          case EntryError.conflict:
          case EntryError.goneOnServer:
          case EntryError.deleteConflict:
            return const SendReport(SendResult.conflict);
          case EntryError.accountGone:
          case EntryError.categoryGone:
          case EntryError.tagGone:
          case EntryError.merchantGone:
          case EntryError.merchantRejected:
          case EntryError.tagRejected:
            return const SendReport(SendResult.gone);
          case EntryError.serverError:
          case EntryError.serverErrorUpdate:
          case EntryError.serverErrorDelete:
            return const SendReport(SendResult.serverError);
          default:
            return SendReport(SendResult.refused, code: code);
        }
      case SyncState.pendingCreate:
      case SyncState.pendingUpdate:
      case SyncState.pendingDelete:
        switch (code) {
          case null:
            return const SendReport(SendResult.saved);
          case EntryError.offline:
            return const SendReport(SendResult.offline);
          case EntryError.network:
          case EntryError.timeout:
            return const SendReport(SendResult.uncertain);
          case EntryError.serverError:
            return const SendReport(SendResult.serverError);
          case EntryError.unexpected:
          case EntryError.serverProblem:
          case EntryError.redirected:
            return const SendReport(SendResult.serverProblem);
          case EntryError.rateLimited:
            return const SendReport(SendResult.serverBusy);
          case EntryError.wrongFamily:
            return const SendReport(SendResult.wrongFamily);
          default:
            return EntryError.isKeyProblem(code)
                ? const SendReport(SendResult.keyProblem)
                : const SendReport(SendResult.saved);
        }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _entries.removeListener(load);
    _categories.removeListener(load);
    _family.removeListener(load);
    _holder.removeListener(load);
    _budgets?.removeListener(load);
    super.dispose();
  }
}

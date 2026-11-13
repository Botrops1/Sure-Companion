import 'package:flutter/foundation.dart';

import '../data/db/database_holder.dart';
import '../data/db/database_opener.dart';
import '../data/repo/categories_repository.dart';
import '../data/repo/entries_repository.dart';
import '../data/repo/family_settings_repository.dart';
import '../domain/category.dart';
import '../domain/entry.dart';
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
    SafeLogger? logger,
    DateTime Function()? clock,
  }) : _log = logger ?? SafeLogger.instance,
       _clock = clock ?? DateTime.now {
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
  final SafeLogger _log;
  final DateTime Function() _clock;

  bool _loaded = false;
  Future<void>? _running;
  bool _again = false;
  bool _disposed = false;

  List<EntryCategory> _categoryList = const [];
  Map<String, String> _categoryLabels = const {};
  List<Entry> _notSynced = const [];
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

  /// How many of them there are.
  int get notSyncedCount => _notSynced.length;

  /// Entries that are waiting to be sent (they will go by themselves).
  int get waitingCount => _notSynced.where((e) => e.isWaiting).length;

  /// Entries that stopped with a problem and wait for the user (rule 6).
  int get needsAttentionCount =>
      _notSynced.where((e) => e.needsAttention).length;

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

  /// A category's label (also one the server stopped listing), or null if the
  /// phone does not know it.
  String? categoryLabel(String? id) => id == null ? null : _categoryLabels[id];

  /// The account of the last saved entry. The form starts with it.
  String? get lastUsedAccountId => _lastUsedAccountId;

  /// The family's date format in Sure's `strftime` spelling, for example
  /// `%d.%m.%Y`.
  String get dateFormat => _dateFormat;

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
      if (_disposed) return;
      _categoryList = [
        for (final c in all)
          if (!c.isGone) c,
      ];
      _categoryLabels = {for (final c in all) c.id: c.label};
      _notSynced = notSynced;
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
  Future<SavedEntry> save(EntryDraft draft) async {
    final entry = await _entries.createLocal(draft);
    _log.log(LogEvent.entrySaved, count: 1);
    return SavedEntry(entry.localId, _send(entry.localId));
  }

  Future<SendReport> _send(String localId) async {
    try {
      await _sync.syncNow();
      return reportFor(await _entries.byId(localId));
    } catch (e) {
      // The entry is saved. Whatever went wrong while sending is not allowed to
      // reach the screen as an unhandled error. Only the type is logged.
      _log.log(LogEvent.uiError, error: e);
      return const SendReport(SendResult.saved);
    }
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
          case EntryError.accountGone:
          case EntryError.categoryGone:
            return const SendReport(SendResult.gone);
          case EntryError.serverError:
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
    super.dispose();
  }
}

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
import '../sync/entry_uploader.dart';
import 'connection_controller.dart';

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

/// What the entry form and the home screen show about entries and categories.
/// Reads only the local database (plan 3.1).
class EntriesController extends ChangeNotifier {
  EntriesController(
    this._entries,
    this._categories,
    this._family,
    this._holder,
    this._connection,
    this._uploader, {
    SafeLogger? logger,
  }) : _log = logger ?? SafeLogger.instance {
    _entries.addListener(load);
    _categories.addListener(load);
    _family.addListener(load);
    _holder.addListener(load);
  }

  final EntriesRepository _entries;
  final CategoriesRepository _categories;
  final FamilySettingsRepository _family;
  final DatabaseHolder _holder;
  final ConnectionController _connection;
  final EntryUploader _uploader;
  final SafeLogger _log;

  bool _loaded = false;
  Future<void>? _running;
  bool _again = false;
  bool _disposed = false;

  List<EntryCategory> _categoryList = const [];
  int _notSynced = 0;
  String? _lastUsedAccountId;
  String _dateFormat = '%Y-%m-%d';

  /// False until the first read of the database has finished.
  bool get loaded => _loaded;

  /// Categories the user may pick: everything the server still lists, as a
  /// plain list sorted by name (children under their parent).
  List<EntryCategory> get categories => _categoryList;

  /// Entries that the server does not have yet (waiting, unclear or in
  /// trouble). M4 breaks this down.
  int get notSyncedCount => _notSynced;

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
      final count = await _entries.countNotSynced();
      final last = await _entries.lastUsedAccountId();
      final family = await _family.load();
      if (_disposed) return;
      _categoryList = [
        for (final c in all)
          if (!c.isGone) c,
      ];
      _notSynced = count;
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

  /// Saves [draft] in the database, then (without waiting) sends it. The
  /// returned future completes after the database write, so the screen may
  /// say "Saved" as soon as it returns (plan 6.4 rule 1). [SavedEntry.sending]
  /// reports how the send went.
  Future<SavedEntry> save(EntryDraft draft) async {
    final entry = await _entries.createLocal(draft);
    _log.log(LogEvent.entrySaved, count: 1);
    return SavedEntry(entry.localId, _send(entry.localId));
  }

  Future<SendReport> _send(String localId) async {
    try {
      final opening = await _connection.openSession();
      final session = opening.session;
      if (session == null) {
        final (result, code) = _whyNotConnected(opening.phase);
        await _entries.markNotSent(localId, code);
        _log.log(LogEvent.entryNotSent, count: 1);
        return SendReport(result);
      }
      final outcome = await _uploader.upload(localId, session);
      switch (outcome.status) {
        case UploadStatus.sent:
          return const SendReport(SendResult.sent);
        case UploadStatus.skipped:
          return const SendReport(SendResult.saved);
        case UploadStatus.unauthorized:
        case UploadStatus.forbidden:
          // Let the home screen show the red "key problem" card too.
          await _connection.checkConnection(force: true);
          return const SendReport(SendResult.keyProblem);
        case UploadStatus.rateLimited:
          return const SendReport(SendResult.serverBusy);
        case UploadStatus.rejected:
          return SendReport(SendResult.refused, code: outcome.code);
        case UploadStatus.differs:
          return const SendReport(SendResult.differs);
        case UploadStatus.failed:
          return const SendReport(SendResult.serverProblem);
        case UploadStatus.uncertain:
          return SendReport(
            outcome.code == 'server_error'
                ? SendResult.serverError
                : SendResult.uncertain,
          );
      }
    } catch (e) {
      // The entry is saved. Whatever went wrong while sending is not allowed to
      // reach the screen as an unhandled error. Only the type is logged.
      _log.log(LogEvent.uiError, error: e);
      return const SendReport(SendResult.saved);
    }
  }

  /// Why a send could not even start, as a screen result and the entry's
  /// `last_error` code.
  static (SendResult, String) _whyNotConnected(ConnectionPhase phase) {
    switch (phase) {
      case ConnectionPhase.offline:
        return (SendResult.offline, 'offline');
      case ConnectionPhase.noKey:
      case ConnectionPhase.keyRejected:
      case ConnectionPhase.forbidden:
        return (SendResult.keyProblem, 'key_problem');
      case ConnectionPhase.wrongFamily:
        return (SendResult.wrongFamily, 'wrong_family');
      case ConnectionPhase.rateLimited:
        return (SendResult.serverBusy, 'rate_limited');
      case ConnectionPhase.serverProblem:
      case ConnectionPhase.loading:
      case ConnectionPhase.unchecked:
      case ConnectionPhase.connected:
      case ConnectionPhase.storageError:
      case ConnectionPhase.databaseError:
        return (SendResult.serverProblem, 'server_problem');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _entries.removeListener(load);
    _categories.removeListener(load);
    _family.removeListener(load);
    _holder.removeListener(load);
    _uploader.dispose();
    super.dispose();
  }
}

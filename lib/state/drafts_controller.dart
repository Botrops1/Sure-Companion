import 'package:flutter/foundation.dart';

import '../data/db/database_holder.dart';
import '../data/db/database_opener.dart';
import '../data/repo/drafts_repository.dart';
import '../domain/draft.dart';
import '../security/secret_store.dart';

/// The drafts the home screen lists (decision Q25), newest first. Reads only
/// the local database and reloads by itself when it changes, also when saving
/// an entry removed a draft ([entriesChanges]).
class DraftsController extends ChangeNotifier {
  DraftsController(this._drafts, this._holder, {this.entriesChanges}) {
    _drafts.addListener(load);
    _holder.addListener(load);
    entriesChanges?.addListener(load);
  }

  final DraftsRepository _drafts;
  final DatabaseHolder _holder;

  /// Saving an entry from a draft removes the draft; this says when.
  final Listenable? entriesChanges;

  bool _loaded = false;
  Future<void>? _running;
  bool _again = false;
  bool _disposed = false;
  List<Draft> _list = const [];

  bool get loaded => _loaded;

  /// Newest first.
  List<Draft> get drafts => _list;

  Draft? byId(String? id) {
    for (final d in _list) {
      if (d.id == id) return d;
    }
    return null;
  }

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
      final list = await _drafts.loadAll();
      if (_disposed) return;
      _list = list;
    } catch (e) {
      // A storage failure is reported by the connection controller. The list
      // stays as it was.
      if (e is! SecretStoreException && e is! DatabaseOpenException) rethrow;
    }
    _loaded = true;
    if (!_disposed) notifyListeners();
  }

  /// Returns only after the draft is in the database.
  Future<String> create(DraftContent content) => _drafts.create(content);

  /// False when the draft was deleted meanwhile.
  Future<bool> update(String id, DraftContent content) =>
      _drafts.update(id, content);

  Future<void> delete(String id) => _drafts.delete(id);

  /// Examples for the mask editor's test box.
  Future<List<String>> sourceTextsOf(String package) =>
      _drafts.sourceTextsOf(package);

  @override
  void dispose() {
    _disposed = true;
    _drafts.removeListener(load);
    _holder.removeListener(load);
    entriesChanges?.removeListener(load);
    super.dispose();
  }
}

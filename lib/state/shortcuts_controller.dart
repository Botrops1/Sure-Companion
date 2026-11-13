import 'package:flutter/foundation.dart';

import '../data/db/database_holder.dart';
import '../data/db/database_opener.dart';
import '../data/repo/shortcuts_repository.dart';
import '../domain/shortcut.dart';
import '../security/secret_store.dart';

/// What the home screen and the shortcut screens show: the user's shortcuts in
/// their order. Reads only the local database (plan 3.1) and reloads by itself
/// when it changes.
///
/// Whether a shortcut still points at things that exist depends on accounts,
/// categories, tags and merchants; the screens check that with
/// `checkShortcut` (see `lib/ui/shortcut_checks.dart`).
class ShortcutsController extends ChangeNotifier {
  ShortcutsController(this._shortcuts, this._holder) {
    _shortcuts.addListener(load);
    _holder.addListener(load);
  }

  final ShortcutsRepository _shortcuts;
  final DatabaseHolder _holder;

  bool _loaded = false;
  Future<void>? _running;
  bool _again = false;
  bool _disposed = false;
  List<Shortcut> _list = const [];

  /// False until the first read of the database has finished.
  bool get loaded => _loaded;

  /// In the user's order.
  List<Shortcut> get shortcuts => _list;

  Shortcut? byId(String? id) {
    for (final s in _list) {
      if (s.id == id) return s;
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
      final list = await _shortcuts.loadAll();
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

  Future<String> create(ShortcutDraft draft) => _shortcuts.create(draft);

  /// False when the shortcut was deleted meanwhile.
  Future<bool> update(String id, ShortcutDraft draft) =>
      _shortcuts.update(id, draft);

  Future<void> delete(String id) => _shortcuts.delete(id);

  /// For `ReorderableListView.onReorderItem`: [newIndex] is the position the
  /// shortcut ends up at.
  Future<void> reorder(int oldIndex, int newIndex) async {
    if (oldIndex < 0 || oldIndex >= _list.length) return;
    newIndex = newIndex.clamp(0, _list.length - 1);
    if (newIndex == oldIndex) return;
    final next = [..._list];
    next.insert(newIndex, next.removeAt(oldIndex));
    // Show the new order at once; the database write follows.
    _list = next;
    notifyListeners();
    await _shortcuts.reorder([for (final s in next) s.id]);
  }

  @override
  void dispose() {
    _disposed = true;
    _shortcuts.removeListener(load);
    _holder.removeListener(load);
    super.dispose();
  }
}

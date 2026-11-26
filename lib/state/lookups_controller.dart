import 'package:flutter/foundation.dart';

import '../data/db/database_holder.dart';
import '../data/db/database_opener.dart';
import '../data/repo/entries_repository.dart';
import '../data/repo/lookups_repository.dart';
import '../domain/category.dart';
import '../domain/category_order.dart';
import '../domain/merchant.dart';
import '../domain/note_suggestions.dart';
import '../domain/tag.dart';
import '../security/secret_store.dart';

/// What the entry form and the pickers show besides categories: tags,
/// merchants, the "most used" counts, the category order setting and the earlier
/// notes. Reads only the local database (plan 3.1) and reloads by itself when it
/// changes.
class LookupsController extends ChangeNotifier {
  LookupsController(this._lookups, this._holder, this._entries) {
    _lookups.addListener(load);
    _holder.addListener(load);
    // Saving an entry counts its category and remembers its note.
    _entries.addListener(load);
  }

  final LookupsRepository _lookups;
  final EntriesRepository _entries;
  final DatabaseHolder _holder;

  bool _loaded = false;
  Future<void>? _running;
  bool _again = false;
  bool _disposed = false;

  List<EntryTag> _tags = const [];
  Map<String, EntryTag> _tagsById = const {};
  List<EntryMerchant> _merchants = const [];
  Map<String, EntryMerchant> _merchantsById = const {};
  Map<String, int> _usage = const {};
  List<NoteCandidate> _notes = const [];
  CategorySort _sort = CategorySort.use;

  /// False until the first read of the database has finished.
  bool get loaded => _loaded;

  /// The tags the user may pick (the ones the server still lists), by name.
  List<EntryTag> get tags => [
    for (final t in _tags)
      if (!t.isGone) t,
  ];

  /// A tag the phone knows (also one the server stopped listing), or null.
  EntryTag? tagById(String id) => _tagsById[id];

  /// Makes a tag on the phone (issue #61); the server gets it with the next
  /// sync. A name that a tag already has returns that tag. Null for an empty
  /// name. The tag is in [tags] when this returns.
  Future<EntryTag?> createTag(String typed) async {
    final tag = await _lookups.addPendingTag(typed, DateTime.now());
    await load();
    return tag;
  }

  /// The merchants the user may pick (the ones the server still lists), by
  /// name.
  List<EntryMerchant> get merchants => [
    for (final m in _merchants)
      if (!m.isGone) m,
  ];

  /// A merchant the phone knows (also one the server stopped listing), or null.
  EntryMerchant? merchantById(String? id) =>
      id == null ? null : _merchantsById[id];

  /// How the category list is sorted.
  CategorySort get categorySort => _sort;

  /// Use counts by category id.
  Map<String, int> get categoryUsage => _usage;

  /// [categories] grouped under their parents and sorted the way the user
  /// chose (plan 14, M6).
  List<CategoryGroup> categoryGroups(Iterable<EntryCategory> categories) =>
      groupCategories(categories, _sort, _usage);

  /// Changes and remembers the category order.
  Future<void> setCategorySort(CategorySort sort) async {
    _sort = sort;
    notifyListeners();
    await _lookups.setCategorySort(sort);
  }

  /// Up to three earlier notes that fit what has been typed (after three
  /// letters).
  List<String> noteSuggestions(String typed) => suggestNotes(_notes, typed);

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
      final tags = await _lookups.loadTags();
      final merchants = await _lookups.loadMerchants();
      final usage = await _lookups.loadCategoryUsage();
      final notes = await _lookups.loadNotes();
      final sort = await _lookups.categorySort();
      if (_disposed) return;
      _tags = tags;
      _tagsById = {for (final t in tags) t.id: t};
      _merchants = merchants;
      _merchantsById = {for (final m in merchants) m.id: m};
      _usage = usage;
      _notes = notes;
      _sort = sort;
    } catch (e) {
      // A storage failure is reported by the connection controller. The values
      // stay as they were.
      if (e is! SecretStoreException && e is! DatabaseOpenException) rethrow;
    }
    _loaded = true;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _lookups.removeListener(load);
    _holder.removeListener(load);
    _entries.removeListener(load);
    super.dispose();
  }
}

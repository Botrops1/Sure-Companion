import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/money.dart';
import '../domain/shortcut.dart';
import '../domain/widget_snapshot.dart';
import '../security/home_widgets.dart';
import 'accounts_controller.dart';
import 'drafts_controller.dart';
import 'entries_controller.dart';
import 'lock_controller.dart';
import 'lookups_controller.dart';
import 'shortcut_lookups.dart';
import 'shortcuts_controller.dart';

/// Draws the picture of one shortcut button (PNG bytes), or null if it cannot.
typedef WidgetTileRenderer = Future<Uint8List?> Function(
  WidgetShortcut shortcut,
);

/// Draws the picture of the drafts button for [count] waiting drafts (issue
/// #57: grey with none, green with the number on it otherwise), or null.
typedef DraftsTileRenderer = Future<Uint8List?> Function(int count);

/// The tile name of the drafts button. Not a shortcut id (those are UUIDs).
const String draftsTileId = '_drafts';

/// Keeps the Android home-screen widgets up to date (issue #30): whenever the
/// accounts, shortcuts, categories or the app lock change, it builds a fresh
/// [WidgetSnapshot] and hands it to [HomeWidgets].
///
/// Reads only what the controllers already hold (plan 3.1). Nothing is sent
/// before everything has loaded, so a half-started app never overwrites good
/// widget data with an empty list. A changed lock setting is written at once
/// (no waiting), so balances disappear from the plain file as soon as the lock
/// is switched on.
class WidgetSyncController {
  WidgetSyncController(
    this._widgets,
    this._accounts,
    this._shortcuts,
    this._entries,
    this._lookups,
    this._drafts,
    this._lock,
    this._renderTile,
    this._renderDrafts, [
    this._delay = const Duration(milliseconds: 400),
  ]);

  final HomeWidgets _widgets;
  final AccountsController _accounts;
  final ShortcutsController _shortcuts;
  final EntriesController _entries;
  final LookupsController _lookups;
  final DraftsController _drafts;
  final LockController _lock;
  final WidgetTileRenderer _renderTile;
  final DraftsTileRenderer _renderDrafts;
  final Duration _delay;

  final Map<String, Uint8List> _tileCache = {};
  Timer? _timer;
  Future<void>? _running;
  bool _again = false;
  bool _started = false;
  bool _disposed = false;
  bool _lastLockOn = false;
  String? _lastSent;

  /// Starts listening. Call once, after the controllers exist.
  void start() {
    if (_started) return;
    _started = true;
    for (final source in _sources) {
      source.addListener(_changed);
    }
    _changed();
  }

  List<Listenable> get _sources => [
    _accounts,
    _shortcuts,
    _entries,
    _lookups,
    _drafts,
    _lock,
  ];

  bool get _ready =>
      _accounts.loaded &&
      _shortcuts.loaded &&
      _entries.loaded &&
      _lookups.loaded &&
      _drafts.loaded &&
      _lock.phase != LockPhase.loading;

  /// Fail closed: if the lock setting could not be read, treat it as on.
  bool get _lockOn => _lock.enabled || _lock.loadFailed;

  void _changed() {
    if (_disposed || !_ready) return;
    final lockOn = _lockOn;
    final lockChanged = lockOn != _lastLockOn;
    _lastLockOn = lockOn;
    _timer?.cancel();
    if (lockChanged) {
      unawaited(flush());
    } else {
      _timer = Timer(_delay, () => unawaited(flush()));
    }
  }

  /// Writes the snapshot now (unless nothing changed since the last write).
  Future<void> flush() {
    final running = _running;
    if (running != null) {
      _again = true;
      return running;
    }
    return _running = _loop();
  }

  Future<void> _loop() async {
    try {
      do {
        _again = false;
        if (_disposed || !_ready) break;
        await _writeOnce();
      } while (_again && !_disposed);
    } finally {
      _running = null;
    }
  }

  Future<void> _writeOnce() async {
    final lockOn = _lockOn;
    final lookups = shortcutLookupsOf(_accounts, _entries, _lookups);
    final categories = {for (final c in _entries.categories) c.id: c};
    final snapshot = buildWidgetSnapshot(
      locale: _accounts.money.locale,
      lockOn: lockOn,
      shortcuts: _shortcuts.shortcuts,
      accounts: _accounts.onHome,
      categoryById: (id) => categories[id],
      hasProblem: (Shortcut s) => checkShortcut(s, lookups).any,
      digitsOf: minorUnitDigits,
      draftCount: _drafts.drafts.length,
      balancesAt: _accounts.updatedAt,
    );
    final tiles = <String, Uint8List>{};
    for (final s in snapshot.shortcuts) {
      final key = '${s.tile.name}|${s.colorHex}|${s.iconName}|${s.letter}';
      var bytes = _tileCache[key];
      if (bytes == null) {
        bytes = await _renderTile(s);
        if (bytes != null) _tileCache[key] = bytes;
      }
      if (bytes != null) tiles[s.id] = bytes;
    }
    // The drafts button: one picture per count (the number is drawn on it).
    final count = snapshot.draftCount;
    final draftsKey = 'drafts|${count > 99 ? 100 : count}';
    var draftsBytes = _tileCache[draftsKey];
    if (draftsBytes == null) {
      draftsBytes = await _renderDrafts(count);
      if (draftsBytes != null) _tileCache[draftsKey] = draftsBytes;
    }
    if (draftsBytes != null) tiles[draftsTileId] = draftsBytes;
    final json = snapshot.toJson();
    // Tiles are part of what was sent: the same text with other pictures is a
    // change too (a category got a new colour).
    final signature =
        '$json|${[for (final e in tiles.entries) '${e.key}:${e.value.length}:${Object.hashAll(e.value)}'].join(',')}';
    if (signature == _lastSent) return;
    _lastSent = signature;
    await _widgets.update(json, tiles);
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
    if (_started) {
      for (final source in _sources) {
        source.removeListener(_changed);
      }
    }
  }
}

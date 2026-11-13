import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../security/secret_store.dart';
import 'app_database.dart';
import 'database_opener.dart';

/// Opens the database once, on first use, and hands the same instance to every
/// repository. If opening fails, the next call tries again (the "Try again"
/// button). Listeners are told when the database has just been opened, so
/// screens that came up empty can load their data.
class DatabaseHolder extends ChangeNotifier {
  DatabaseHolder(this._open);

  /// For tests: wraps a database that is already open.
  DatabaseHolder.of(AppDatabase database) : _open = (() async => database);

  /// The real thing: the encrypted file in the app's private folder.
  factory DatabaseHolder.encrypted(SecretStore store) {
    return DatabaseHolder(() async {
      final dir = await getApplicationSupportDirectory();
      return openEncryptedDatabase(
        store: store,
        file: File(p.join(dir.path, 'sure_companion.db')),
      );
    });
  }

  final Future<AppDatabase> Function() _open;
  Future<AppDatabase>? _future;

  /// Throws [SecretStoreException] or [DatabaseOpenException].
  Future<AppDatabase> get() {
    final existing = _future;
    if (existing != null) return existing;
    final future = _open();
    _future = future;
    future.then(
      (_) => notifyListeners(),
      onError: (_) {
        if (identical(_future, future)) _future = null;
      },
    );
    return future;
  }

  Future<void> close() async {
    final future = _future;
    _future = null;
    if (future != null) await (await future).close();
  }
}

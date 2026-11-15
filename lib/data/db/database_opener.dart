import 'dart:io';
import 'dart:math';

import 'package:drift/native.dart';
import 'package:sqlite3/sqlite3.dart';

import '../../security/safe_logger.dart';
import '../../security/secret_store.dart';
import 'app_database.dart';

/// The database exists but cannot be used. Carries no message on purpose:
/// SQLite messages can contain file paths.
class DatabaseOpenException implements Exception {
  const DatabaseOpenException();

  @override
  String toString() => 'DatabaseOpenException';
}

/// Name of the Keystore-backed entry that holds the database key.
const databaseKeyName = 'db_key';

/// 32 random bytes as 64 hex characters (plan 5).
String generateDatabaseKey([Random? random]) {
  final rng = random ?? Random.secure();
  final buffer = StringBuffer();
  for (var i = 0; i < 32; i++) {
    buffer.write(rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
  }
  return buffer.toString();
}

final RegExp _keyPattern = RegExp(r'^[0-9a-f]{64}$');

/// Is [key] a usable database key? The background check (issue #17) opens the
/// database only when this is true, because [openEncryptedDatabase] would
/// delete a file whose key is missing and start fresh, which only the app
/// itself may do.
bool isValidDatabaseKey(String? key) =>
    key != null && _keyPattern.hasMatch(key);

/// Opens the encrypted database in [file], creating the key on first start.
///
/// - The key lives only in [store] (Android Keystore), never in the database
///   or in a log.
/// - The key is stored **before** the database file is created, so a file
///   never exists without its key.
/// - If the key is gone but a database file exists (for example the app's data
///   was cleared in a way that kept the file), the file can never be read
///   again. Plan 5: the app then starts fresh. A storage *error* is not the
///   same as a missing key: it throws [SecretStoreException] and deletes
///   nothing.
Future<AppDatabase> openEncryptedDatabase({
  required SecretStore store,
  required File file,
  SafeLogger? logger,
}) async {
  final log = logger ?? SafeLogger.instance;

  var key = await store.read(databaseKeyName);
  if (key == null || !_keyPattern.hasMatch(key)) {
    if (await file.exists()) {
      log.log(LogEvent.databaseReset);
      await _deleteDatabaseFiles(file);
    }
    key = generateDatabaseKey();
    await file.parent.create(recursive: true);
    await store.write(databaseKeyName, key);
  }

  final database = AppDatabase(
    NativeDatabase.createInBackground(file, setup: cipherSetup(key)),
  );
  try {
    // Opens the file now, so a wrong key fails here and not later.
    await database.customSelect('SELECT count(*) FROM sqlite_master').get();
  } catch (e) {
    log.log(LogEvent.databaseError, error: e);
    try {
      await database.close();
    } catch (_) {}
    throw const DatabaseOpenException();
  }
  return database;
}

/// Applies the key and refuses to continue unless SQLCipher is really loaded.
/// Plain SQLite would ignore `PRAGMA key` and write an UNENCRYPTED file, which
/// must never happen silently. Runs when the file is opened.
DatabaseSetup cipherSetup(String hexKey) {
  if (!_keyPattern.hasMatch(hexKey)) {
    throw ArgumentError('The database key must be 64 hex characters');
  }
  return (Database raw) => applyCipherKey(raw, hexKey);
}

void applyCipherKey(Database raw, String hexKey) {
  // Only hex characters reach the statement (checked above).
  raw.execute('PRAGMA key = "x\'$hexKey\'"');
  // The app and the background check (issue #17) can both have the file open.
  // Write-ahead logging means a reader never blocks a writer (and the other way
  // round), so only two writes at the very same moment can collide; the wait
  // time lets SQLite retry for a short while where it can. A collision costs
  // one failed save or one skipped check, never a lost entry.
  raw.execute('PRAGMA busy_timeout = 5000');
  raw.execute('PRAGMA journal_mode = WAL');
  final version = raw.select('PRAGMA cipher_version');
  if (version.isEmpty || version.first.values.first == null) {
    throw StateError('SQLCipher is not available');
  }
}

Future<void> _deleteDatabaseFiles(File file) async {
  for (final suffix in const ['', '-wal', '-shm', '-journal']) {
    final f = File('${file.path}$suffix');
    if (await f.exists()) await f.delete();
  }
}

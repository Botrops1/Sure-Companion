import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/db/app_database.dart';
import 'package:sure_companion/data/db/database_holder.dart';
import 'package:sure_companion/data/db/database_opener.dart';
import 'package:sure_companion/security/safe_logger.dart';
import 'package:sure_companion/security/secret_store.dart';

import '../support/memory_secret_store.dart';

const plainHeader = 'SQLite format 3';

void main() {
  late Directory dir;
  late File file;
  late MemorySecretStore store;
  late SafeLogger log;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('sure_companion_db_test');
    file = File('${dir.path}/test.db');
    store = MemorySecretStore();
    log = SafeLogger();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<AppDatabase> open() =>
      openEncryptedDatabase(store: store, file: file, logger: log);

  Future<void> putSetting(AppDatabase db, String key, String value) => db
      .into(db.settingsTable)
      .insertOnConflictUpdate(
        SettingsTableCompanion(key: Value(key), value: Value(value)),
      );

  Future<String?> getSetting(AppDatabase db, String key) async {
    final rows = await (db.select(
      db.settingsTable,
    )..where((t) => t.key.equals(key))).get();
    return rows.isEmpty ? null : rows.single.value;
  }

  test(
    'first start: creates a random 64-hex key in the secure store',
    () async {
      final db = await open();
      await db.close();
      final key = store.values[databaseKeyName]!;
      expect(key, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(generateDatabaseKey(), isNot(generateDatabaseKey()));
    },
  );

  test(
    'the file on disk is encrypted: no plain header, no readable text',
    () async {
      final db = await open();
      await putSetting(db, 'secret_marker', 'Test Wallet 12,50 EUR');
      await db.close();

      final bytes = file.readAsBytesSync();
      expect(bytes.length, greaterThan(1000));
      expect(
        String.fromCharCodes(bytes.take(plainHeader.length)),
        isNot(plainHeader),
      );
      final text = String.fromCharCodes(bytes);
      expect(text, isNot(contains('Test Wallet')));
      expect(text, isNot(contains('secret_marker')));
      expect(text, isNot(contains('CREATE TABLE')));
    },
  );

  test('data survives closing and opening again with the same key', () async {
    var db = await open();
    await putSetting(db, 'k', 'v');
    await db.close();

    db = await open();
    expect(await getSetting(db, 'k'), 'v');
    await db.close();
  });

  test('a wrong key cannot open the file and changes nothing', () async {
    final db = await open();
    await putSetting(db, 'k', 'v');
    await db.close();
    final before = file.readAsBytesSync();

    store.values[databaseKeyName] = generateDatabaseKey(); // a different key
    await expectLater(open(), throwsA(isA<DatabaseOpenException>()));
    expect(file.readAsBytesSync(), before);
    // The wrong key was not replaced either. Nothing is deleted on an error.
    expect(store.values[databaseKeyName], isNot(equals(null)));
    expect(log.entries.map((e) => e.event), contains(LogEvent.databaseError));
  });

  test('a lost key with an old file: starts fresh with a new key', () async {
    var db = await open();
    await putSetting(db, 'k', 'v');
    await db.close();
    final oldKey = store.values.remove(databaseKeyName)!;

    db = await open();
    expect(await getSetting(db, 'k'), isNull, reason: 'old data is unreadable');
    await db.close();
    expect(store.values[databaseKeyName], isNot(oldKey));
    expect(log.entries.map((e) => e.event), contains(LogEvent.databaseReset));
  });

  test('a damaged key entry is treated like a lost key', () async {
    var db = await open();
    await db.close();
    store.values[databaseKeyName] = 'not-a-key';
    db = await open();
    await db.close();
    expect(store.values[databaseKeyName], matches(RegExp(r'^[0-9a-f]{64}$')));
  });

  test('a broken secure store throws and deletes nothing', () async {
    final db = await open();
    await putSetting(db, 'k', 'v');
    await db.close();
    final before = file.readAsBytesSync();

    store.failing = true;
    await expectLater(open(), throwsA(isA<SecretStoreException>()));
    store.failing = false;
    expect(file.readAsBytesSync(), before, reason: 'file untouched');

    final again = await open();
    expect(await getSetting(again, 'k'), 'v', reason: 'same key still works');
    await again.close();
  });

  test('the key is stored before the file exists', () async {
    expect(file.existsSync(), isFalse);
    final db = await open();
    expect(store.values.containsKey(databaseKeyName), isTrue);
    await db.close();
  });

  test('a key that is not 64 hex characters is refused', () {
    expect(() => cipherSetup('abc'), throwsArgumentError);
    expect(
      () => cipherSetup('x\' ; DROP TABLE x; --${'a' * 40}'),
      throwsArgumentError,
    );
  });

  test('schema version is 12 and the M2, M3, M6, M8, budgets, diagnostics, draft and pending-tag tables exist', () async {
    final db = await open();
    expect(db.schemaVersion, 12);
    final tables = await db
        .customSelect("SELECT name FROM sqlite_master WHERE type = 'table'")
        .get();
    final names = tables.map((r) => r.read<String>('name')).toSet();
    expect(
      names,
      containsAll([
        'settings',
        'family_settings',
        'accounts',
        'categories',
        'entries',
        'shortcuts',
        'budgets',
        'diagnostics',
        'drafts',
        'notification_apps',
        'notification_masks',
        'pending_tags',
      ]),
    );
    await db.close();
  });

  group('DatabaseHolder', () {
    test('opens once and shares the instance; tells listeners', () async {
      var opened = 0;
      var notified = 0;
      final holder = DatabaseHolder(() async {
        opened++;
        return open();
      });
      holder.addListener(() => notified++);
      final a = await holder.get();
      final b = await holder.get();
      expect(identical(a, b), isTrue);
      expect(opened, 1);
      expect(notified, 1);
      await holder.close();
    });

    test('after a failure the next call tries again', () async {
      store.failing = true;
      final holder = DatabaseHolder(open);
      await expectLater(holder.get(), throwsA(isA<SecretStoreException>()));
      store.failing = false;
      final db = await holder.get();
      expect(db.schemaVersion, 12);
      await holder.close();
    });
  });

  test('isValidDatabaseKey accepts only a 64-hex key (the background check '
      'opens the database only with one)', () {
    expect(isValidDatabaseKey(generateDatabaseKey()), isTrue);
    expect(isValidDatabaseKey(null), isFalse);
    expect(isValidDatabaseKey(''), isFalse);
    expect(isValidDatabaseKey('abc'), isFalse);
    expect(isValidDatabaseKey('G' * 64), isFalse);
    expect(isValidDatabaseKey('a' * 63), isFalse);
  });

  test(
    'the app and the background check can both have the file open '
    '(issue #17): write-ahead logging, and each sees what the other wrote',
    () async {
      final app = await open();
      final background = await open(); // same file, same key
      addTearDown(() async {
        await app.close();
        await background.close();
      });

      final mode = await app.customSelect('PRAGMA journal_mode').getSingle();
      expect(mode.data.values.single, 'wal');

      await putSetting(app, 'a', '1');
      await putSetting(background, 'b', '2');
      expect(await getSetting(background, 'a'), '1');
      expect(await getSetting(app, 'b'), '2');
    },
  );

  test('the file stays encrypted in write-ahead mode: the side file has no '
      'readable text either', () async {
    final db = await open();
    await putSetting(db, 'visible_marker_key', 'visible_marker_value');
    // Not closed yet: the newest data may still be in the -wal side file.
    final wal = File('${file.path}-wal');
    final text = wal.existsSync()
        ? String.fromCharCodes(wal.readAsBytesSync())
        : '';
    expect(text.contains('visible_marker'), isFalse);
    expect(text.contains('SQLite format 3'), isFalse);
    await db.close();
    expect(
      String.fromCharCodes(file.readAsBytesSync()).contains('visible_marker'),
      isFalse,
    );
  });
}

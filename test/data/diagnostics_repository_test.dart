import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/repo/diagnostics_repository.dart';
import 'package:sure_companion/security/safe_logger.dart';
import 'package:sure_companion/state/diagnostics_persister.dart';

import '../support/test_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final t0 = DateTime.utc(2026, 11, 15, 10);
  var tick = 0;
  SafeLogger newLogger() =>
      SafeLogger(clock: () => t0.add(Duration(seconds: tick++)));

  test('saved events come back with every field, oldest first', () async {
    final repo = DiagnosticsRepository(memoryHolder());
    final logger = newLogger()
      ..log(
        LogEvent.httpResponse,
        method: LogHttpMethod.patch,
        pathTemplate: '/transactions/:id',
        statusCode: 422,
        count: 2,
        duration: const Duration(milliseconds: 80),
        error: const FormatException('secret text'),
      )
      ..log(LogEvent.syncDone);
    await repo.append(logger.takeUnsaved());
    final loaded = await repo.load();
    expect(loaded.map((e) => e.format()), [
      for (final e in logger.entries) e.format(),
    ]);
    expect(loaded.first.method, LogHttpMethod.patch);
    expect(loaded.first.errorType, 'FormatException');
    expect(loaded.first.format(), isNot(contains('secret')));
  });

  test('keeps only the newest 200 rows', () async {
    final repo = DiagnosticsRepository(memoryHolder());
    final logger = SafeLogger(capacity: 500);
    for (var i = 0; i < 250; i++) {
      logger.log(LogEvent.syncDone, count: i);
    }
    final all = logger.takeUnsaved();
    await repo.append(all.sublist(0, 120));
    await repo.append(all.sublist(120));
    final loaded = await repo.load();
    expect(loaded, hasLength(200));
    expect(loaded.first.count, 50);
    expect(loaded.last.count, 249);
  });

  test('an event name this version does not know is skipped', () async {
    final holder = memoryHolder();
    final repo = DiagnosticsRepository(holder);
    final logger = newLogger()..log(LogEvent.appStart);
    await repo.append(logger.takeUnsaved());
    final db = await holder.get();
    await db.customStatement(
      "INSERT INTO diagnostics (time, event) VALUES (1700000000, 'fromTheFuture')",
    );
    expect((await repo.load()).map((e) => e.event), [LogEvent.appStart]);
  });

  test('a new run starts with the events of the run before', () async {
    final holder = memoryHolder();
    final repo = DiagnosticsRepository(holder);

    final first = newLogger();
    final firstSaver = DiagnosticsPersister(first, repo);
    await firstSaver.start();
    first
      ..log(LogEvent.appStart)
      ..log(LogEvent.syncStart)
      ..log(LogEvent.uiError, error: StateError('x'));
    await firstSaver.flush();
    firstSaver.stop();

    // "Android killed the app": a new logger, the same database.
    final second = newLogger();
    final secondSaver = DiagnosticsPersister(second, repo);
    second.log(LogEvent.appStart);
    await secondSaver.start();
    expect(second.entries.map((e) => e.event), [
      LogEvent.appStart,
      LogEvent.syncStart,
      LogEvent.uiError,
      LogEvent.appStart,
    ]);
    // The restored events are not written a second time.
    await secondSaver.flush();
    secondSaver.stop();
    expect((await repo.load()), hasLength(4));
  });

  test(
    'writes are batched: nothing before the delay, one write after',
    () async {
      final repo = _CountingRepo(memoryHolder());
      final logger = newLogger();
      final saver = DiagnosticsPersister(
        logger,
        repo,
        delay: const Duration(milliseconds: 50),
      );
      await saver.start();
      for (var i = 0; i < 30; i++) {
        logger.log(LogEvent.syncDone, count: i);
      }
      expect(repo.appends, isEmpty);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(repo.appends, [30]);
      saver.stop();
    },
  );

  test(
    'a failed write is retried with the next one, nothing is lost',
    () async {
      final repo = _CountingRepo(memoryHolder())..failNext = true;
      final logger = newLogger();
      final saver = DiagnosticsPersister(logger, repo);
      await saver.start();
      logger.log(LogEvent.syncStart);
      await saver.flush(); // fails
      expect(repo.appends, isEmpty);
      logger.log(LogEvent.syncDone);
      await saver.flush();
      expect(repo.appends, [2]);
      expect((await repo.load()).map((e) => e.event), [
        LogEvent.syncStart,
        LogEvent.syncDone,
      ]);
      // A failure adds no log line of its own.
      expect(logger.entries, hasLength(2));
      saver.stop();
    },
  );
  test(
    'refresh shows events another process saved, and writes its own',
    () async {
      final holder = memoryHolder();
      final repo = DiagnosticsRepository(holder);
      final logger = newLogger();
      final saver = DiagnosticsPersister(logger, repo);
      await saver.start();
      logger
        ..log(LogEvent.appStart)
        ..log(LogEvent.syncStart);
      // The background check: its own logger and its own connection to the same
      // database. It writes after the app has started.
      final background = SafeLogger(
        clock: () => t0.add(const Duration(minutes: 5)),
      )..log(LogEvent.backgroundCheckStart);
      background.log(LogEvent.backgroundCheckDone, count: 2);
      await DiagnosticsRepository(holder).append(background.takeUnsaved());

      expect(
        logger.entries.map((e) => e.event),
        isNot(contains(LogEvent.backgroundCheckStart)),
        reason: 'without a refresh the list does not know',
      );

      await saver.refresh();
      expect(logger.entries.map((e) => e.event), [
        LogEvent.appStart,
        LogEvent.syncStart,
        LogEvent.backgroundCheckStart,
        LogEvent.backgroundCheckDone,
      ]);
      // What the app had logged is in the database now, once.
      expect(await repo.load(), hasLength(4));
      // A second refresh changes nothing and writes nothing twice.
      await saver.refresh();
      expect(logger.entries, hasLength(4));
      expect(await repo.load(), hasLength(4));
      saver.stop();
    },
  );

  test('refresh after a failed write keeps the list and retries', () async {
    final repo = _CountingRepo(memoryHolder())..failNext = true;
    final logger = newLogger();
    final saver = DiagnosticsPersister(logger, repo);
    await saver.start();
    logger
      ..log(LogEvent.appStart)
      ..log(LogEvent.syncStart);
    await saver.refresh(); // the write fails, nothing is lost
    expect(logger.entries.map((e) => e.event), [
      LogEvent.appStart,
      LogEvent.syncStart,
    ]);
    // The next refresh writes the two that were put back.
    await saver.refresh();
    expect(await repo.load(), hasLength(2));
    expect(logger.entries, hasLength(2));
    saver.stop();
  });
}

class _CountingRepo extends DiagnosticsRepository {
  _CountingRepo(super.holder);
  final List<int> appends = [];
  bool failNext = false;

  @override
  Future<void> append(List<LogEntry> entries) async {
    if (failNext) {
      failNext = false;
      throw StateError('disk');
    }
    appends.add(entries.length);
    return super.append(entries);
  }
}

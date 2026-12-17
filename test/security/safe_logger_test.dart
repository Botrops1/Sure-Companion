import 'dart:ui' show ErrorCallback;

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/security/safe_logger.dart';

class _SecretError implements Exception {
  _SecretError(this.message);
  final String message;
  @override
  String toString() => 'SecretError: $message';
}

void main() {
  final fixedTime = DateTime.utc(2026, 11, 12, 19, 30, 5);
  SafeLogger newLogger({int capacity = 200}) =>
      SafeLogger(capacity: capacity, clock: () => fixedTime);

  test('formats an HTTP event with only allowed fields', () {
    final logger = newLogger();
    logger.log(
      LogEvent.httpResponse,
      method: LogHttpMethod.get,
      pathTemplate: '/transactions/:id',
      statusCode: 200,
      count: 3,
      duration: const Duration(milliseconds: 42),
    );
    expect(
      logger.entries.single.format(),
      '2026-11-12T19:30:05.000Z httpResponse GET /transactions/:id '
      'status=200 count=3 ms=42',
    );
  });

  test('a real path (with an id, query or host) is replaced, not logged', () {
    final logger = newLogger();
    for (final bad in [
      '/transactions/3f2b8c1e-5d4a-4c1e-9b7a-1234567890ab',
      '/transactions/123',
      '/transactions?search=Bakery',
      'https://example.invalid/api/v1/accounts',
      '/Test Wallet',
      '',
    ]) {
      logger.log(LogEvent.httpFailure, pathTemplate: bad);
    }
    for (final entry in logger.entries) {
      expect(entry.pathTemplate, SafeLogger.invalidPlaceholder);
      expect(entry.format(), isNot(contains('Wallet')));
      expect(entry.format(), isNot(contains('example')));
      expect(entry.format(), isNot(contains('Bakery')));
    }
  });

  test('accepts the path templates the app will use', () {
    final logger = newLogger();
    logger.log(LogEvent.httpResponse, pathTemplate: '/family_settings');
    logger.log(
      LogEvent.httpResponse,
      pathTemplate: '/accounts/:id/transactions',
    );
    expect(logger.entries.map((e) => e.pathTemplate), [
      '/family_settings',
      '/accounts/:id/transactions',
    ]);
  });

  test('an exception is logged by type only, never by message', () {
    final logger = newLogger();
    logger.log(
      LogEvent.uiError,
      error: _SecretError('amount 12,50 EUR, key abc123'),
    );
    final line = logger.entries.single.format();
    expect(line, contains('error=_SecretError'));
    expect(line, isNot(contains('12,50')));
    expect(line, isNot(contains('abc123')));
  });

  test('status codes outside 100..599 are dropped', () {
    final logger = newLogger();
    logger.log(LogEvent.httpResponse, statusCode: 12050);
    logger.log(LogEvent.httpResponse, statusCode: 404);
    expect(logger.entries.map((e) => e.statusCode), [null, 404]);
  });

  test('keeps only the most recent entries (default capacity 200)', () {
    final logger = newLogger();
    for (var i = 0; i < 250; i++) {
      logger.log(LogEvent.syncDone, count: i);
    }
    expect(logger.entries.length, 200);
    expect(logger.entries.first.count, 50);
    expect(logger.entries.last.count, 249);
  });

  test('the entries list cannot be modified from outside', () {
    final logger = newLogger()..log(LogEvent.appStart);
    expect(() => logger.entries.clear(), throwsUnsupportedError);
  });

  group('installSafeErrorHandlers', () {
    late FlutterExceptionHandler? savedHandler;
    late ErrorCallback? savedPlatformHandler;

    setUp(() {
      savedHandler = FlutterError.onError;
      savedPlatformHandler = PlatformDispatcher.instance.onError;
    });
    tearDown(() {
      FlutterError.onError = savedHandler;
      PlatformDispatcher.instance.onError = savedPlatformHandler;
    });

    test('Flutter and platform errors are logged by type only', () {
      final logger = newLogger();
      installSafeErrorHandlers(logger);

      FlutterError.onError!(
        FlutterErrorDetails(exception: _SecretError('note: Bakery 12,50')),
      );
      final handled = PlatformDispatcher.instance.onError!(
        _SecretError('token xyz'),
        StackTrace.empty,
      );

      expect(handled, isTrue);
      expect(logger.entries.map((e) => e.event), [
        LogEvent.uiError,
        LogEvent.platformError,
      ]);
      for (final entry in logger.entries) {
        expect(entry.format(), contains('error=_SecretError'));
        expect(entry.format(), isNot(contains('Bakery')));
        expect(entry.format(), isNot(contains('xyz')));
      }
    });
  });

  group('where an error came from (issue #97)', () {
    // The shape of a release build's trace. Invented file names.
    final trace = StackTrace.fromString(
      '#0      _HomeState.build (package:sure_companion/ui/home_screen.dart:123:5)\n'
      '#1      StatelessElement.build (package:flutter/src/widgets/framework.dart:5826:12)\n'
      '#2      _Gate.update (package:sure_companion/state/sync_controller.dart:45:9)\n'
      '#3      main (package:sure_companion/main.dart:7:3)\n',
    );

    test('adds the first two places in the app next to the type', () {
      final logger = newLogger()
        ..log(LogEvent.uiError, error: TypeError(), stack: trace);
      expect(
        logger.entries.single.errorType,
        'TypeError@home_screen.dart:123>sync_controller.dart:45',
      );
      expect(
        logger.entries.single.format(),
        endsWith(
          'uiError error=TypeError@home_screen.dart:123>sync_controller.dart:45',
        ),
      );
    });

    test('no trace, or no readable place: the type alone, as before', () {
      final logger = newLogger()
        ..log(LogEvent.uiError, error: TypeError())
        ..log(LogEvent.uiError, error: TypeError(), stack: StackTrace.empty)
        ..log(
          LogEvent.uiError,
          error: TypeError(),
          stack: StackTrace.fromString(
            '#0      abs 000000723d6fd1ec virt 00000000001151ec _kDartIsolateSnapshotInstructions+0x1\n'
            '#1      _rootRun (dart:async/zone.dart:1525:13)\n',
          ),
        );
      expect(logger.entries.map((e) => e.errorType), [
        'TypeError',
        'TypeError',
        'TypeError',
      ]);
    });

    test('none from the app: the first two places in Flutter or a package', () {
      final logger = newLogger()
        ..log(
          LogEvent.uiError,
          error: TypeError(),
          stack: StackTrace.fromString(
            '#0      _rootRun (dart:async/zone.dart:1525:13)\n'
            '#1      Element.update (package:flutter/src/widgets/framework.dart:5512:7)\n'
            '#2      Element.update (package:flutter/src/widgets/framework.dart:5512:7)\n'
            '#3      Consumer.build (package:provider/src/consumer.dart:180:12)\n'
            '#4      RenderBox.layout (package:flutter/src/rendering/box.dart:10:1)\n',
          ),
        )
        ..log(
          LogEvent.platformError,
          error: StateError('Test Wallet 12,50'),
          stack: StackTrace.fromString(
            '#0      Foo.bar (package:flutter/material.dart:3)\n',
          ),
        );
      expect(logger.entries.map((e) => e.errorType), [
        'TypeError@flutter/widgets:framework.dart:5512>provider:consumer.dart:180',
        'StateError@flutter:material.dart:3',
      ]);
    });

    test('a place in the app wins over places in Flutter', () {
      final logger = newLogger()
        ..log(
          LogEvent.uiError,
          error: TypeError(),
          stack: StackTrace.fromString(
            '#0      Element.update (package:flutter/src/widgets/framework.dart:5512:7)\n'
            '#1      _HomeState.build (package:sure_companion/ui/home_screen.dart:9:5)\n',
          ),
        );
      expect(logger.entries.single.errorType, 'TypeError@home_screen.dart:9');
    });

    test('only a file name and a number are taken, never anything else', () {
      final logger = newLogger()
        ..log(
          LogEvent.uiError,
          error: _SecretError('note: Bakery 12,50'),
          stack: StackTrace.fromString(
            // A frame whose text carries data, and a name that is no code path.
            '#0      Foo.bar (package:sure_companion/ui/Test Wallet.dart:5:1)\n'
            '#1      Foo.baz (package:sure_companion/ui/12,50 Bakery.dart:9:1)\n'
            '#2      Foo.qux (package:sure_companion/data/repo/entries_repository.dart:77:1, Secret bakery note 4711)\n',
          ),
        );
      final text = logger.entries.single.format();
      expect(text, endsWith('error=_SecretError@entries_repository.dart:77'));
      expect(text, isNot(contains('Wallet')));
      expect(text, isNot(contains('Bakery')));
      expect(text, isNot(contains('4711')));
    });

    test('the same place twice is named once', () {
      final logger = newLogger()
        ..log(
          LogEvent.uiError,
          error: TypeError(),
          stack: StackTrace.fromString(
            '#0      a (package:sure_companion/ui/home_screen.dart:1:1)\n'
            '#1      b (package:sure_companion/ui/home_screen.dart:1:9)\n',
          ),
        );
      expect(logger.entries.single.errorType, 'TypeError@home_screen.dart:1');
    });

    test('the error handlers pass the trace on', () {
      final savedFlutter = FlutterError.onError;
      final savedPlatform = PlatformDispatcher.instance.onError;
      addTearDown(() {
        FlutterError.onError = savedFlutter;
        PlatformDispatcher.instance.onError = savedPlatform;
      });
      final logger = newLogger();
      installSafeErrorHandlers(logger);
      FlutterError.onError!(
        FlutterErrorDetails(exception: TypeError(), stack: trace),
      );
      PlatformDispatcher.instance.onError!(TypeError(), trace);
      expect(logger.entries.map((e) => e.errorType), [
        'TypeError@home_screen.dart:123>sync_controller.dart:45',
        'TypeError@home_screen.dart:123>sync_controller.dart:45',
      ]);
    });
  });

  group('reloadFrom (issue #96)', () {
    LogEntry at(int second, LogEvent event, {int? count}) => LogEntry(
      time: DateTime.utc(2026, 12, 9, 5, 0, second),
      event: event,
      count: count,
    );

    test('shows what the database holds, in time order', () {
      final logger = newLogger()..log(LogEvent.appStart);
      logger.takeUnsaved(); // saved elsewhere, as the persister does
      // Saved in a different order than the events happened (the background
      // check writes when it ends; the app writes in batches).
      logger.reloadFrom([
        at(10, LogEvent.syncStart),
        at(5, LogEvent.backgroundCheckStart),
        at(6, LogEvent.backgroundCheckDone, count: 1),
        at(10, LogEvent.syncDone),
      ]);
      expect(logger.entries.map((e) => e.event), [
        LogEvent.backgroundCheckStart,
        LogEvent.backgroundCheckDone,
        LogEvent.syncStart,
        LogEvent.syncDone,
      ]);
    });

    test('events not saved yet stay, at the end, and nothing doubles', () {
      final logger = newLogger()
        ..log(LogEvent.appStart)
        ..log(LogEvent.syncStart);
      // Neither is saved yet.
      logger.reloadFrom([at(1, LogEvent.backgroundCheckStart)]);
      expect(logger.entries.map((e) => e.event), [
        LogEvent.backgroundCheckStart,
        LogEvent.appStart,
        LogEvent.syncStart,
      ]);
    });

    test('keeps only the newest entries up to the capacity', () {
      final logger = newLogger(capacity: 3);
      logger.reloadFrom([
        for (var i = 0; i < 6; i++) at(i, LogEvent.syncDone, count: i),
      ]);
      expect(logger.entries.map((e) => e.count), [3, 4, 5]);
    });
  });
}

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
}

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sure_companion/api/api_result.dart';
import 'package:sure_companion/api/sure_api_client.dart';
import 'package:sure_companion/domain/server_address.dart';
import 'package:sure_companion/security/safe_logger.dart';

/// Shaped like Sure v0.7.6 `family_settings/show.json.jbuilder`. Invented data.
const familyJson = {
  'id': '11111111-2222-3333-4444-555555555555',
  'name': 'Test Family',
  'currency': 'EUR',
  'locale': 'de',
  'date_format': '%d.%m.%Y',
  'country': 'DE',
  'timezone': 'Europe/Berlin',
  'month_start_day': 1,
  'moniker': 'Family',
  'default_account_sharing': 'shared',
  'custom_enabled_currencies': false,
  'enabled_currencies': ['EUR'],
  'created_at': '2026-01-01T00:00:00Z',
  'updated_at': '2026-01-01T00:00:00Z',
};

const secretKey = 'test-key-0123456789abcdef0123456789abcdef';

ServerAddress address([String text = 'https://sure.example.org']) =>
    ServerAddress.parse(text, allowUnencrypted: false).address!;

http.Response json(Object body, [int status = 200]) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  late SafeLogger log;
  setUp(() => log = SafeLogger());

  SureApiClient clientFor(
    Future<http.Response> Function(http.Request) handler, {
    Duration probeTimeout = const Duration(seconds: 3),
    Duration requestTimeout = const Duration(seconds: 20),
  }) => SureApiClient(
    httpClient: MockClient(handler),
    logger: log,
    probeTimeout: probeTimeout,
    requestTimeout: requestTimeout,
  );

  group('probe (GET /up)', () {
    test('2xx means reachable, and no key is sent', () async {
      late http.Request seen;
      final client = clientFor((r) async {
        seen = r;
        return http.Response('OK', 200);
      });
      expect(await client.probe(address()), isTrue);
      expect(seen.method, 'GET');
      expect(seen.url.toString(), 'https://sure.example.org/up');
      expect(
        seen.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('x-api-key')),
      );
      expect(
        seen.headers.keys.map((k) => k.toLowerCase()),
        isNot(contains('authorization')),
      );
    });

    test('500, 404 and redirects are not "reachable"', () async {
      for (final status in [500, 502, 404, 301, 302]) {
        final client = clientFor((_) async => http.Response('', status));
        expect(await client.probe(address()), isFalse, reason: '$status');
      }
    });

    test('a network error is not reachable (and does not throw)', () async {
      final client = clientFor((_) async => throw http.ClientException('boom'));
      expect(await client.probe(address()), isFalse);
    });

    test('a slow server is cut off after the probe timeout', () async {
      final client = clientFor(
        (_) => Completer<http.Response>().future, // never answers
        probeTimeout: const Duration(milliseconds: 30),
      );
      expect(await client.probe(address()), isFalse);
    });

    test('a path prefix in the address is kept', () async {
      late Uri url;
      final client = clientFor((r) async {
        url = r.url;
        return http.Response('OK', 200);
      });
      await client.probe(address('https://sure.example.org:8443/sure/'));
      expect(url.toString(), 'https://sure.example.org:8443/sure/up');
    });
  });

  group('fetchFamilySettings', () {
    test('sends the key in X-Api-Key and parses id and name', () async {
      late http.Request seen;
      final client = clientFor((r) async {
        seen = r;
        return json(familyJson);
      });
      final result = await client.fetchFamilySettings(address(), secretKey);
      expect(result, isA<ApiOk<dynamic>>());
      final family = (result as ApiOk).value;
      expect(family.id, familyJson['id']);
      expect(family.name, 'Test Family');
      expect(
        seen.url.toString(),
        'https://sure.example.org/api/v1/family_settings',
      );
      expect(seen.headers['X-Api-Key'], secretKey);
      expect(seen.headers['Accept'], 'application/json');
      // The key is in the header only, never in the URL.
      expect(seen.url.toString(), isNot(contains(secretKey)));
    });

    test('redirects are never followed', () async {
      late http.Request seen;
      final client = clientFor((r) async {
        seen = r;
        return http.Response(
          '',
          302,
          headers: {'location': 'https://other.example.org/'},
        );
      });
      final result = await client.fetchFamilySettings(address(), secretKey);
      expect(seen.followRedirects, isFalse);
      expect((result as ApiErr).failure.kind, ApiFailureKind.redirected);
    });

    test('maps status codes to failures', () async {
      const expected = {
        401: ApiFailureKind.unauthorized,
        403: ApiFailureKind.forbidden,
        429: ApiFailureKind.rateLimited,
        500: ApiFailureKind.serverError,
        503: ApiFailureKind.serverError,
        404: ApiFailureKind.unexpected,
        422: ApiFailureKind.unexpected,
      };
      for (final entry in expected.entries) {
        final client = clientFor((_) async => json({'error': 'x'}, entry.key));
        final result = await client.fetchFamilySettings(address(), secretKey);
        final failure = (result as ApiErr).failure;
        expect(failure.kind, entry.value, reason: '${entry.key}');
        expect(failure.statusCode, entry.key);
      }
    });

    test('429 reads Retry-After', () async {
      final client = clientFor(
        (_) async => http.Response('', 429, headers: {'retry-after': '120'}),
      );
      final result = await client.fetchFamilySettings(address(), secretKey);
      expect((result as ApiErr).failure.retryAfter, const Duration(minutes: 2));
    });

    test('a 200 that is not JSON (another service) is "unexpected"', () async {
      final client = clientFor(
        (_) async => http.Response('<html>Login</html>', 200),
      );
      final result = await client.fetchFamilySettings(address(), secretKey);
      expect((result as ApiErr).failure.kind, ApiFailureKind.unexpected);
    });

    test('JSON without an id is "unexpected"', () async {
      for (final body in [
        <String, dynamic>{},
        {'name': 'x'},
        [1, 2],
        'text',
      ]) {
        final client = clientFor((_) async => json(body));
        final result = await client.fetchFamilySettings(address(), secretKey);
        expect((result as ApiErr).failure.kind, ApiFailureKind.unexpected);
      }
    });

    test('network errors and timeouts do not throw', () async {
      var client = clientFor((_) async => throw http.ClientException('x'));
      var result = await client.fetchFamilySettings(address(), secretKey);
      expect((result as ApiErr).failure.kind, ApiFailureKind.network);

      client = clientFor(
        (_) => Completer<http.Response>().future,
        requestTimeout: const Duration(milliseconds: 30),
      );
      result = await client.fetchFamilySettings(address(), secretKey);
      expect((result as ApiErr).failure.kind, ApiFailureKind.timeout);
    });
  });

  group('logging', () {
    test('holds method, template, status, duration. Nothing private', () async {
      final client = clientFor((_) async => json(familyJson));
      await client.fetchFamilySettings(
        address('https://secret-host.example.org'),
        secretKey,
      );
      await clientFor(
        (_) async => throw http.ClientException(
          'cannot reach https://secret-host.example.org with $secretKey',
        ),
      ).fetchFamilySettings(address(), secretKey);

      final all = log.entries.map((e) => e.format()).join('\n');
      expect(all, contains('httpResponse GET /family_settings status=200'));
      expect(all, contains('httpFailure GET /family_settings'));
      expect(all, contains('error=ClientException'));
      for (final secret in [
        secretKey,
        'secret-host',
        'Test Family',
        familyJson['id'] as String,
        'sure.example.org',
        'api/v1',
      ]) {
        expect(all, isNot(contains(secret)), reason: secret);
      }
    });
  });
}

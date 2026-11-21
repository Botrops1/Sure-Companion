import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sure_companion/api/api_account.dart';
import 'package:sure_companion/api/api_result.dart';
import 'package:sure_companion/api/family_settings.dart';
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

/// Shaped like Sure v0.7.6 `accounts/_account.json.jbuilder`. Invented data.
Map<String, dynamic> accountJson(
  String id,
  String name, {
  String type = 'depository',
  int cents = 1250,
  String currency = 'EUR',
  String status = 'active',
}) => {
  'id': id,
  'name': name,
  'balance': '€12.50',
  'balance_cents': cents,
  'cash_balance': '€12.50',
  'cash_balance_cents': cents,
  'currency': currency,
  'classification': 'asset',
  'account_type': type,
  'subtype': null,
  'status': status,
  'institution_name': null,
  'institution_domain': null,
  'created_at': '2026-01-01T00:00:00Z',
  'updated_at': '2026-01-01T00:00:00Z',
};

Map<String, dynamic> accountsPage(
  List<Map<String, dynamic>> accounts, {
  int page = 1,
  int totalPages = 1,
}) => {
  'accounts': accounts,
  'pagination': {
    'page': page,
    'per_page': 100,
    'total_count': accounts.length,
    'total_pages': totalPages,
  },
};

const secretKey = 'test-key-0123456789abcdef0123456789abcdef';

ServerAddress address([String text = 'https://sure.example.org']) =>
    ServerAddress.parse(text).address!;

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
      expect((await client.probe(address())).isReachable, isTrue);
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
        expect(
          (await client.probe(address())).isReachable,
          isFalse,
          reason: '$status',
        );
      }
    });

    test('a network error is not reachable (and does not throw)', () async {
      final client = clientFor((_) async => throw http.ClientException('boom'));
      expect((await client.probe(address())).isReachable, isFalse);
    });

    test('a slow server is cut off after the probe timeout', () async {
      final client = clientFor(
        (_) => Completer<http.Response>().future, // never answers
        probeTimeout: const Duration(milliseconds: 30),
      );
      expect((await client.probe(address())).isReachable, isFalse);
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
      expect(family.currency, 'EUR');
      expect(family.locale, 'de');
      expect(family.dateFormat, '%d.%m.%Y');
      expect(family.timezone, 'Europe/Berlin');
      expect(family.monthStartDay, 1);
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
        // A missing thing is its own kind since M5 (deleted in the web app).
        404: ApiFailureKind.notFound,
        418: ApiFailureKind.unexpected,
        // Sure refusing data (422) is its own kind since M3.
        422: ApiFailureKind.rejected,
      };
      for (final entry in expected.entries) {
        final client = clientFor((_) async => json({'error': 'x'}, entry.key));
        final result = await client.fetchFamilySettings(address(), secretKey);
        final failure = (result as ApiErr).failure;
        expect(failure.kind, entry.value, reason: '${entry.key}');
        expect(failure.statusCode, entry.key);
      }
    });

    test('a month start day outside 1 to 28 falls back to 1', () async {
      final client = clientFor(
        (_) async => json({...familyJson, 'month_start_day': 31}),
      );
      final result = await client.fetchFamilySettings(address(), secretKey);
      expect((result as ApiOk<FamilySettings>).value.monthStartDay, 1);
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
        {'id': 'abc', 'name': 'x'}, // no currency
        {...familyJson, 'id': ''},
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

  group('fetchAccounts', () {
    test('sends the key, asks for 100 per page, parses the fields', () async {
      late http.Request seen;
      final client = clientFor((r) async {
        seen = r;
        return json(
          accountsPage([
            accountJson('a1', 'Test Wallet', cents: 123456),
            accountJson('a2', 'Test Card', type: 'credit_card', cents: -500),
          ]),
        );
      });
      final result = await client.fetchAccounts(address(), secretKey);
      final accounts = (result as ApiOk<List<ApiAccount>>).value;
      expect(accounts.map((a) => a.id), ['a1', 'a2']);
      expect(accounts[0].name, 'Test Wallet');
      expect(accounts[0].balanceCents, 123456);
      expect(accounts[0].cashBalanceCents, 123456);
      expect(accounts[0].currency, 'EUR');
      expect(accounts[0].accountType, 'depository');
      expect(accounts[0].classification, 'asset');
      expect(accounts[0].subtype, isNull);
      expect(accounts[0].status, 'active');
      expect(accounts[1].accountType, 'credit_card');
      expect(accounts[1].balanceCents, -500);

      expect(seen.method, 'GET');
      expect(seen.url.path, '/api/v1/accounts');
      expect(seen.url.queryParameters, {'page': '1', 'per_page': '100'});
      expect(seen.headers['X-Api-Key'], secretKey);
      expect(seen.url.toString(), isNot(contains(secretKey)));
    });

    test('reads every page and joins them in order', () async {
      final pagesAsked = <String>[];
      final client = clientFor((r) async {
        final page = int.parse(r.url.queryParameters['page']!);
        pagesAsked.add('$page');
        return json(
          accountsPage(
            [accountJson('p$page', 'Account $page')],
            page: page,
            totalPages: 3,
          ),
        );
      });
      final result = await client.fetchAccounts(address(), secretKey);
      expect((result as ApiOk<List<ApiAccount>>).value.map((a) => a.id), [
        'p1',
        'p2',
        'p3',
      ]);
      expect(pagesAsked, ['1', '2', '3']);
    });

    test('a failure on a later page returns the failure, not a part', () async {
      final client = clientFor((r) async {
        final page = int.parse(r.url.queryParameters['page']!);
        if (page == 2) return json({'error': 'x'}, 500);
        return json(accountsPage([accountJson('p$page', 'A')], totalPages: 2));
      });
      final result = await client.fetchAccounts(address(), secretKey);
      expect((result as ApiErr).failure.kind, ApiFailureKind.serverError);
    });

    test('stops after a fixed number of pages', () async {
      var calls = 0;
      final client = clientFor((r) async {
        calls++;
        return json(
          accountsPage([accountJson('p$calls', 'A')], totalPages: 9999),
        );
      });
      await client.fetchAccounts(address(), secretKey);
      expect(calls, SureApiClient.maxAccountPages);
    });

    test('an empty list is a valid answer', () async {
      final client = clientFor((_) async => json(accountsPage([])));
      final result = await client.fetchAccounts(address(), secretKey);
      expect((result as ApiOk<List<ApiAccount>>).value, isEmpty);
    });

    test('one malformed account makes the whole answer "unexpected"', () async {
      final broken = accountJson('a2', 'B')..remove('balance_cents');
      final client = clientFor(
        (_) async => json(accountsPage([accountJson('a1', 'A'), broken])),
      );
      final result = await client.fetchAccounts(address(), secretKey);
      expect((result as ApiErr).failure.kind, ApiFailureKind.unexpected);
    });

    test('401 is "unauthorized" and the log holds only the template', () async {
      final client = clientFor((_) async => json({'error': 'x'}, 401));
      final result = await client.fetchAccounts(address(), secretKey);
      expect((result as ApiErr).failure.kind, ApiFailureKind.unauthorized);
      final all = log.entries.map((e) => e.format()).join('\n');
      expect(all, contains('httpResponse GET /accounts status=401'));
      expect(all, isNot(contains('per_page')));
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

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sure_companion/api/sure_api_client.dart';
import 'package:sure_companion/security/safe_logger.dart';

const testKey = 'test-key-0123456789abcdef0123456789abcdef';
const otherKey = 'other-key-fedcba9876543210fedcba9876543210';
const familyId = '11111111-2222-3333-4444-555555555555';

/// A pretend Sure v0.7.6 server for tests. Invented data only.
class FakeSure {
  /// Hosts that answer. Any other host fails like an unreachable server.
  final Set<String> upHosts = {};

  /// Keys the server accepts.
  final Set<String> validKeys = {testKey};

  String family = familyId;
  String familyName = 'Test Family';
  String familyLocale = 'de';

  /// If set, `/api/v1/family_settings` answers with this status.
  int? familyStatus;

  /// If set, the next `/api/v1/family_settings` calls throw a network error.
  int failFamilyCalls = 0;

  /// The accounts the server lists, shaped like `accounts/_account.json.jbuilder`.
  final List<Map<String, dynamic>> accounts = [];

  /// If set, `/api/v1/accounts` answers with this status.
  int? accountsStatus;

  /// The next `/api/v1/accounts` calls throw a network error.
  int failAccountsCalls = 0;

  /// `/api/v1/accounts` answers 500 for this page number only.
  int? failAccountsPage;

  /// Page size used when the app asks for fewer than it has (tests of paging).
  int? forcedPerPage;

  /// Adds or replaces an account. Invented data only.
  void setAccount(
    String id,
    String name, {
    String type = 'depository',
    int cents = 0,
    String currency = 'EUR',
    String status = 'active',
  }) {
    accounts.removeWhere((a) => a['id'] == id);
    accounts.add({
      'id': id,
      'name': name,
      'balance': '€0.00',
      'balance_cents': cents,
      'cash_balance': '€0.00',
      'cash_balance_cents': cents,
      'currency': currency,
      'classification': type == 'credit_card' || type == 'loan'
          ? 'liability'
          : 'asset',
      'account_type': type,
      'subtype': null,
      'status': status,
      'institution_name': null,
      'institution_domain': null,
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
    });
  }

  void removeAccount(String id) => accounts.removeWhere((a) => a['id'] == id);

  final List<http.Request> requests = [];

  List<String> get hostsAsked => [for (final r in requests) r.url.host];
  List<http.Request> get familyCalls =>
      requests.where((r) => r.url.path.endsWith('/family_settings')).toList();
  List<http.Request> get accountsCalls =>
      requests.where((r) => r.url.path.endsWith('/api/v1/accounts')).toList();

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    if (!upHosts.contains(request.url.host)) {
      throw http.ClientException('unreachable');
    }
    final path = request.url.path;
    if (path.endsWith('/up')) return http.Response('OK', 200);
    if (path.endsWith('/api/v1/family_settings')) {
      if (failFamilyCalls > 0) {
        failFamilyCalls--;
        throw http.ClientException('connection reset');
      }
      if (familyStatus != null) return http.Response('{}', familyStatus!);
      if (!validKeys.contains(request.headers['X-Api-Key'])) {
        return http.Response('{"error":"unauthorized"}', 401);
      }
      return http.Response(
        jsonEncode({
          'id': family,
          'name': familyName,
          'currency': 'EUR',
          'locale': familyLocale,
          'date_format': '%d.%m.%Y',
          'country': 'DE',
          'timezone': 'Europe/Berlin',
          'month_start_day': 1,
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    if (path.endsWith('/api/v1/accounts')) {
      if (failAccountsCalls > 0) {
        failAccountsCalls--;
        throw http.ClientException('connection reset');
      }
      if (accountsStatus != null) {
        return http.Response('{}', accountsStatus!);
      }
      if (!validKeys.contains(request.headers['X-Api-Key'])) {
        return http.Response('{"error":"unauthorized"}', 401);
      }
      final asked = int.parse(request.url.queryParameters['per_page'] ?? '25');
      final perPage = forcedPerPage ?? asked;
      final page = int.parse(request.url.queryParameters['page'] ?? '1');
      if (page == failAccountsPage) return http.Response('{}', 500);
      final totalPages = accounts.isEmpty
          ? 1
          : (accounts.length / perPage).ceil();
      final slice = accounts.skip((page - 1) * perPage).take(perPage).toList();
      return http.Response(
        jsonEncode({
          'accounts': slice,
          'pagination': {
            'page': page,
            'per_page': perPage,
            'total_count': accounts.length,
            'total_pages': totalPages,
          },
        }),
        200,
        headers: {'content-type': 'application/json'},
      );
    }
    return http.Response('', 404);
  }

  SureApiClient client({SafeLogger? logger}) => SureApiClient(
    httpClient: MockClient(handle),
    logger: logger ?? SafeLogger(),
  );
}

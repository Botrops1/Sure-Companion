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

  /// If set, `/api/v1/family_settings` answers with this status.
  int? familyStatus;

  /// If set, the next `/api/v1/family_settings` calls throw a network error.
  int failFamilyCalls = 0;

  final List<http.Request> requests = [];

  List<String> get hostsAsked => [for (final r in requests) r.url.host];
  List<http.Request> get familyCalls =>
      requests.where((r) => r.url.path.endsWith('/family_settings')).toList();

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
          'locale': 'de',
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

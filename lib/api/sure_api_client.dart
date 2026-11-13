// Written for this app. Not copied from Sure's mobile/ folder.
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/server_address.dart';
import '../security/safe_logger.dart';
import 'api_account.dart';
import 'api_result.dart';
import 'family_settings.dart';

/// The only code that builds HTTP requests to a Sure server.
///
/// Rules it keeps (CLAUDE.md, plan sections 6.3 and 10):
/// - It accepts only a [ServerAddress], so the HTTPS / private-HTTP rule has
///   always been applied.
/// - Redirects are never followed.
/// - The API key goes in the `X-Api-Key` header and nowhere else. The health
///   check `/up` sends no key at all.
/// - Logging holds the method, a path template, the status and the duration.
///   Never a URL, a header or a body.
class SureApiClient {
  SureApiClient({
    required http.Client httpClient,
    SafeLogger? logger,
    this.probeTimeout = const Duration(seconds: 3),
    this.requestTimeout = const Duration(seconds: 20),
  }) : _http = httpClient,
       _log = logger ?? SafeLogger.instance;

  final http.Client _http;
  final SafeLogger _log;

  /// `/up` must answer within this time (plan 9.1).
  final Duration probeTimeout;

  /// Whole request, including the body (plan 6.3).
  final Duration requestTimeout;

  /// Health check `GET /up`: no key, not counted by Sure's rate limit.
  /// `true` only for a 2xx answer.
  Future<bool> probe(ServerAddress address) async {
    final result = await _send<bool>(
      address,
      method: LogHttpMethod.get,
      path: '/up',
      pathTemplate: '/up',
      timeout: probeTimeout,
      apiKey: null,
      parse: (_) => true,
    );
    return result is ApiOk<bool>;
  }

  /// `GET /api/v1/family_settings`. Used to check a key and to recognise the
  /// family (plan 6.2 step 2).
  Future<ApiResult<FamilySettings>> fetchFamilySettings(
    ServerAddress address,
    String apiKey,
  ) {
    return _send<FamilySettings>(
      address,
      method: LogHttpMethod.get,
      path: '/api/v1/family_settings',
      // Logged without the /api/v1 prefix, like `/transactions/:id` in plan 10.
      pathTemplate: '/family_settings',
      timeout: requestTimeout,
      apiKey: apiKey,
      parse: (body) => FamilySettings.fromJson(jsonDecode(body)),
    );
  }

  /// `GET /api/v1/accounts`, all pages (100 per page). Returns the whole list
  /// or a failure, never a part of the list: the caller treats accounts that
  /// are missing from the list as gone from the server.
  Future<ApiResult<List<ApiAccount>>> fetchAccounts(
    ServerAddress address,
    String apiKey,
  ) async {
    final all = <ApiAccount>[];
    var page = 1;
    var totalPages = 1;
    while (page <= totalPages) {
      final result = await _send<AccountsPage>(
        address,
        method: LogHttpMethod.get,
        path: '/api/v1/accounts',
        query: {'page': '$page', 'per_page': '100'},
        pathTemplate: '/accounts',
        timeout: requestTimeout,
        apiKey: apiKey,
        parse: (body) => AccountsPage.fromJson(jsonDecode(body)),
      );
      switch (result) {
        case ApiErr(:final failure):
          return ApiErr(failure);
        case ApiOk(:final value):
          all.addAll(value.accounts);
          // A safety stop against a server that keeps growing the page count.
          totalPages = value.totalPages > maxAccountPages
              ? maxAccountPages
              : value.totalPages;
      }
      page++;
    }
    return ApiOk(all);
  }

  /// 20 pages of 100 accounts. Far more than a family has.
  static const int maxAccountPages = 20;

  Future<ApiResult<T>> _send<T>(
    ServerAddress address, {
    required LogHttpMethod method,
    required String path,
    Map<String, String>? query,
    required String pathTemplate,
    required Duration timeout,
    required String? apiKey,
    required T? Function(String body) parse,
  }) async {
    final started = DateTime.now();
    Duration elapsed() => DateTime.now().difference(started);

    try {
      final request =
          http.Request(
              method.name.toUpperCase(),
              address.resolve(path, query: query),
            )
            ..followRedirects = false
            ..headers['Accept'] = 'application/json';
      if (apiKey != null) request.headers['X-Api-Key'] = apiKey;

      final response = await (() async {
        final streamed = await _http.send(request);
        return http.Response.fromStream(streamed);
      })().timeout(timeout);

      _log.log(
        LogEvent.httpResponse,
        method: method,
        pathTemplate: pathTemplate,
        statusCode: response.statusCode,
        duration: elapsed(),
      );

      final status = response.statusCode;
      if (status >= 200 && status < 300) {
        try {
          final value = parse(response.body);
          if (value == null) {
            return ApiErr(
              ApiFailure(ApiFailureKind.unexpected, statusCode: status),
            );
          }
          return ApiOk<T>(value);
        } on FormatException {
          // Not JSON (for example a login page from another service).
          return ApiErr(
            ApiFailure(ApiFailureKind.unexpected, statusCode: status),
          );
        }
      }
      return ApiErr(_failureFor(response));
    } on TimeoutException catch (e) {
      _log.log(
        LogEvent.httpFailure,
        method: method,
        pathTemplate: pathTemplate,
        duration: elapsed(),
        error: e,
      );
      return const ApiErr(ApiFailure(ApiFailureKind.timeout));
    } catch (e) {
      // Only the exception *type* is logged. Its message can contain the URL.
      _log.log(
        LogEvent.httpFailure,
        method: method,
        pathTemplate: pathTemplate,
        duration: elapsed(),
        error: e,
      );
      return const ApiErr(ApiFailure(ApiFailureKind.network));
    }
  }

  static ApiFailure _failureFor(http.Response response) {
    final status = response.statusCode;
    if (status >= 300 && status < 400) {
      return ApiFailure(ApiFailureKind.redirected, statusCode: status);
    }
    switch (status) {
      case 401:
        return ApiFailure(ApiFailureKind.unauthorized, statusCode: status);
      case 403:
        return ApiFailure(ApiFailureKind.forbidden, statusCode: status);
      case 429:
        final seconds = int.tryParse(response.headers['retry-after'] ?? '');
        return ApiFailure(
          ApiFailureKind.rateLimited,
          statusCode: status,
          retryAfter: seconds == null ? null : Duration(seconds: seconds),
        );
    }
    if (status >= 500) {
      return ApiFailure(ApiFailureKind.serverError, statusCode: status);
    }
    return ApiFailure(ApiFailureKind.unexpected, statusCode: status);
  }
}

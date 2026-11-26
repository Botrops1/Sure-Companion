// Written for this app. Not copied from Sure's mobile/ folder.
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../domain/probe_result.dart';
import '../domain/server_address.dart';
import '../security/safe_logger.dart';
import 'api_account.dart';
import 'api_budget.dart';
import 'api_credential.dart';
import 'api_category.dart';
import 'api_login.dart';
import 'api_lookups.dart';
import 'api_result.dart';
import 'api_transaction.dart';
import 'family_settings.dart';
import 'server_transport.dart';

export '../domain/probe_result.dart';

/// The only code that builds HTTP requests to a Sure server.
///
/// Rules it keeps (CLAUDE.md, plan sections 6.3 and 10):
/// - It accepts only a [ServerAddress], so the HTTPS-only rule has always been
///   applied, and the connection trusts only that address's certificate
///   ([ServerTransport]).
/// - Redirects are never followed.
/// - The key goes in one header (`X-Api-Key` for an API key,
///   `Authorization: Bearer` for a login token) and nowhere else.
///   The health check `/up` sends no key at all.
/// - Logging holds the method, a path template, the status and the duration.
///   Never a URL, a header or a body.
class SureApiClient {
  /// Give either [transport] (the real app) or [httpClient] (one fake client
  /// for every address, in tests).
  SureApiClient({
    http.Client? httpClient,
    ServerTransport? transport,
    SafeLogger? logger,
    this.probeTimeout = const Duration(seconds: 3),
    this.requestTimeout = const Duration(seconds: 20),
  }) : assert((httpClient == null) != (transport == null)),
       _transport = transport ?? FixedClientTransport(httpClient!),
       _log = logger ?? SafeLogger.instance;

  final ServerTransport _transport;
  final SafeLogger _log;

  /// `/up` must answer within this time (plan 9.1).
  final Duration probeTimeout;

  /// Whole request, including the body (plan 6.3).
  final Duration requestTimeout;

  /// Health check `GET /up`: no key, not counted by Sure's rate limit.
  /// Reachable only for a 2xx answer. Tells when the server's certificate was
  /// refused, with its fingerprint, so the user can compare and trust it.
  Future<ProbeResult> probe(ServerAddress address) async {
    final connection = _transport.openProbe(address);
    try {
      final result = await _send<bool>(
        address,
        method: LogHttpMethod.get,
        path: '/up',
        pathTemplate: '/up',
        timeout: probeTimeout,
        apiKey: null,
        parse: (_, _) => true,
        via: connection.client,
      );
      if (result is ApiOk<bool>) return ProbeResult.reachable;
      final refused = connection.refusedCertificate;
      if (refused != null) {
        _log.log(LogEvent.certificateRefused);
        return ProbeResult.untrusted(refused);
      }
      return ProbeResult.unreachable;
    } finally {
      connection.close();
    }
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
      parse: (body, _) => FamilySettings.fromJson(jsonDecode(body)),
    );
  }

  /// `POST /api/v1/auth/login` (issue #15). The email and password travel only
  /// in this request body, which is never logged. [otpCode] is the 6-digit code
  /// of an account with two-factor sign-in; without it such an account answers
  /// 401 with [ApiFailure.mfaRequired].
  Future<ApiResult<LoginTokens>> login(
    ServerAddress address, {
    required String email,
    required String password,
    String? otpCode,
    required DeviceInfo device,
  }) {
    return _send<LoginTokens>(
      address,
      method: LogHttpMethod.post,
      path: '/api/v1/auth/login',
      pathTemplate: '/auth/login',
      timeout: requestTimeout,
      apiKey: null,
      body: jsonEncode({
        'email': email,
        'password': password,
        'otp_code': ?otpCode,
        'device': device.toJson(),
      }),
      parse: (body, _) => LoginTokens.fromJson(jsonDecode(body)),
    );
  }

  /// `POST /api/v1/auth/refresh`: a new token pair for the refresh token. The
  /// server ends the old pair, so the caller must store the new one at once.
  Future<ApiResult<LoginTokens>> refreshLogin(
    ServerAddress address, {
    required String refreshToken,
    required DeviceInfo device,
  }) {
    return _send<LoginTokens>(
      address,
      method: LogHttpMethod.post,
      path: '/api/v1/auth/refresh',
      pathTemplate: '/auth/refresh',
      timeout: requestTimeout,
      apiKey: null,
      body: jsonEncode({
        'refresh_token': refreshToken,
        'device': device.toJson(),
      }),
      parse: (body, _) => LoginTokens.fromJson(jsonDecode(body)),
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
        parse: (body, _) => AccountsPage.fromJson(jsonDecode(body)),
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

  /// `GET /api/v1/categories`, all pages (100 per page). The whole list or a
  /// failure, never a part of it (plan 5.1: a category missing from the list
  /// is treated as deleted).
  Future<ApiResult<List<ApiCategory>>> fetchCategories(
    ServerAddress address,
    String apiKey,
  ) async {
    final all = <ApiCategory>[];
    var page = 1;
    var totalPages = 1;
    while (page <= totalPages) {
      final result = await _send<CategoriesPage>(
        address,
        method: LogHttpMethod.get,
        path: '/api/v1/categories',
        query: {'page': '$page', 'per_page': '100'},
        pathTemplate: '/categories',
        timeout: requestTimeout,
        apiKey: apiKey,
        parse: (body, _) => CategoriesPage.fromJson(jsonDecode(body)),
      );
      switch (result) {
        case ApiErr(:final failure):
          return ApiErr(failure);
        case ApiOk(:final value):
          all.addAll(value.categories);
          totalPages = value.totalPages > maxCategoryPages
              ? maxCategoryPages
              : value.totalPages;
      }
      page++;
    }
    return ApiOk(all);
  }

  /// 20 pages of 100 categories. Far more than a family has.
  static const int maxCategoryPages = 20;

  /// `GET /api/v1/tags`: the family's tags (no paging, a plain array).
  Future<ApiResult<List<ApiTag>>> fetchTags(
    ServerAddress address,
    String apiKey,
  ) {
    return _send<List<ApiTag>>(
      address,
      method: LogHttpMethod.get,
      path: '/api/v1/tags',
      pathTemplate: '/tags',
      timeout: requestTimeout,
      apiKey: apiKey,
      parse: (body, _) => ApiTag.listFromJson(jsonDecode(body)),
    );
  }

  /// `POST /api/v1/tags` with `{"tag": {"name", "color"}}` (issue #61). Sure
  /// answers 201 with the tag. A name the family already has is refused with
  /// 422, so the caller looks the name up in the list (a repeated create after
  /// a lost answer ends the same way).
  Future<ApiResult<ApiTag>> createTag(
    ServerAddress address,
    String apiKey,
    String name,
    String color,
  ) {
    return _send<ApiTag>(
      address,
      method: LogHttpMethod.post,
      path: '/api/v1/tags',
      pathTemplate: '/tags',
      timeout: requestTimeout,
      apiKey: apiKey,
      body: jsonEncode({
        'tag': {'name': name, 'color': color},
      }),
      parse: (body, _) => ApiTag.fromJson(jsonDecode(body)),
    );
  }

  /// `GET /api/v1/merchants`: the family's merchants and the provider merchants
  /// seen on the accounts (no paging, a plain array).
  Future<ApiResult<List<ApiMerchant>>> fetchMerchants(
    ServerAddress address,
    String apiKey,
  ) {
    return _send<List<ApiMerchant>>(
      address,
      method: LogHttpMethod.get,
      path: '/api/v1/merchants',
      pathTemplate: '/merchants',
      timeout: requestTimeout,
      apiKey: apiKey,
      parse: (body, _) => ApiMerchant.listFromJson(jsonDecode(body)),
    );
  }

  /// `POST /api/v1/merchants`: Sure 0.7.6 only makes merchants from a CSV
  /// upload (plan 1, question 2, decision Q7). The upload has one column,
  /// `name`, and one row. Sure finds or creates by name, so repeating this is
  /// safe; a name the family already has is skipped, and the answer then lists
  /// no merchant ([MerchantCreateAnswer.merchants] is empty).
  Future<ApiResult<MerchantCreateAnswer>> createMerchant(
    ServerAddress address,
    String apiKey,
    String name,
  ) {
    final boundary = 'sure-companion-${DateTime.now().microsecondsSinceEpoch}';
    final csv = 'name\r\n"${name.replaceAll('"', '""')}"\r\n';
    final body = utf8.encode(
      '--$boundary\r\n'
      'Content-Disposition: form-data; name="file"; filename="merchants.csv"\r\n'
      'Content-Type: text/csv\r\n\r\n'
      '$csv\r\n'
      '--$boundary--\r\n',
    );
    return _send<MerchantCreateAnswer>(
      address,
      method: LogHttpMethod.post,
      path: '/api/v1/merchants',
      pathTemplate: '/merchants',
      timeout: requestTimeout,
      apiKey: apiKey,
      bodyBytes: body,
      contentType: 'multipart/form-data; boundary=$boundary',
      parse: (body, _) => MerchantCreateAnswer.fromJson(jsonDecode(body)),
    );
  }

  /// `POST /api/v1/transactions` with the entry's `external_id`. Sends one
  /// request and never retries: the caller decides what an unclear failure
  /// (timeout, network, 5xx) means (plan 6.4).
  ///
  /// HTTP 201 = created, HTTP 200 = Sure already had this `external_id`
  /// ([ApiTransaction.alreadyExisted]).
  Future<ApiResult<ApiTransaction>> createTransaction(
    ServerAddress address,
    String apiKey,
    NewTransactionRequest request,
  ) {
    return _send<ApiTransaction>(
      address,
      method: LogHttpMethod.post,
      path: '/api/v1/transactions',
      pathTemplate: '/transactions',
      timeout: requestTimeout,
      apiKey: apiKey,
      body: request.toJsonBody(),
      parse: (body, status) => ApiTransaction.fromJson(
        jsonDecode(body),
        alreadyExisted: status == 200,
      ),
    );
  }

  /// `GET /api/v1/transactions` for some accounts and one period, all pages
  /// (100 per page, plan 6.2 step 5). The whole list or a failure; a list that
  /// had to be cut short or left something out says so
  /// ([TransactionsDownload.complete]), because the caller treats a transaction
  /// that is missing from a complete list as deleted on the server.
  Future<ApiResult<TransactionsDownload>> fetchTransactions(
    ServerAddress address,
    String apiKey, {
    required List<String> accountIds,
    required String startDate,
    required String endDate,
    int maxPages = maxTransactionPages,
  }) async {
    final all = <ApiTransaction>[];
    var unreadable = 0;
    var truncated = false;
    var page = 1;
    var totalPages = 1;
    while (page <= totalPages) {
      final result = await _send<TransactionsPage>(
        address,
        method: LogHttpMethod.get,
        path: '/api/v1/transactions',
        query: {
          'account_ids[]': accountIds,
          'start_date': startDate,
          'end_date': endDate,
          'page': '$page',
          'per_page': '100',
        },
        pathTemplate: '/transactions',
        timeout: requestTimeout,
        apiKey: apiKey,
        parse: (body, _) => TransactionsPage.fromJson(jsonDecode(body)),
      );
      switch (result) {
        case ApiErr(:final failure):
          return ApiErr(failure);
        case ApiOk(:final value):
          all.addAll(value.items);
          unreadable += value.unreadable;
          // A safety stop. The list is then marked as not complete, so nothing
          // is concluded from what is missing in it.
          if (value.totalPages > maxPages) truncated = true;
          totalPages = value.totalPages > maxPages
              ? maxPages
              : value.totalPages;
      }
      page++;
    }
    return ApiOk(
      TransactionsDownload(all, unreadable: unreadable, truncated: truncated),
    );
  }

  /// The budget of the period starting on [startDate] with its lines (issue
  /// #18): one `GET /budgets` to find it, one `GET /budgets/:id` to read what is
  /// left. Never the budget category list (reading it can write on the server).
  /// A null value means Sure has no budget for that period.
  Future<ApiResult<ApiBudget?>> fetchBudget(
    ServerAddress address,
    String apiKey, {
    required String startDate,
    required String endDate,
  }) async {
    final list = await _send<List<ApiBudgetListItem>>(
      address,
      method: LogHttpMethod.get,
      path: '/api/v1/budgets',
      query: {'start_date': startDate, 'end_date': endDate, 'per_page': '100'},
      pathTemplate: '/budgets',
      timeout: requestTimeout,
      apiKey: apiKey,
      parse: (body, _) => ApiBudgetListItem.listFromJson(jsonDecode(body)),
    );
    switch (list) {
      case ApiErr(:final failure):
        return ApiErr(failure);
      case ApiOk(:final value):
        // The budget that starts on the first day of the period.
        final match = value
            .where((b) => b.startDate == startDate && !b.personal)
            .firstOrNull;
        if (match == null) return const ApiOk(null);
        final one = await _send<ApiBudget>(
          address,
          method: LogHttpMethod.get,
          path: '/api/v1/budgets/${match.id}',
          pathTemplate: '/budgets/:id',
          timeout: requestTimeout,
          apiKey: apiKey,
          parse: (body, _) => ApiBudget.fromJson(jsonDecode(body)),
        );
        switch (one) {
          case ApiErr(:final failure):
            return ApiErr(failure);
          case ApiOk(:final value):
            return ApiOk(value);
        }
    }
  }

  /// 20 pages of 100 transactions: far more than a month holds.
  static const int maxTransactionPages = 20;

  /// `GET /api/v1/transactions/:id`: the version on the server, read before
  /// every change or delete of a synced entry (plan 7). HTTP 404 is
  /// [ApiFailureKind.notFound].
  Future<ApiResult<ApiTransaction>> fetchTransaction(
    ServerAddress address,
    String apiKey,
    String id,
  ) {
    return _send<ApiTransaction>(
      address,
      method: LogHttpMethod.get,
      path: '/api/v1/transactions/${Uri.encodeComponent(id)}',
      pathTemplate: '/transactions/:id',
      timeout: requestTimeout,
      apiKey: apiKey,
      parse: (body, _) =>
          ApiTransaction.fromJson(jsonDecode(body), alreadyExisted: true),
    );
  }

  /// `PATCH /api/v1/transactions/:id`. One request, never retried here.
  Future<ApiResult<ApiTransaction>> updateTransaction(
    ServerAddress address,
    String apiKey,
    String id,
    UpdateTransactionRequest request,
  ) {
    return _send<ApiTransaction>(
      address,
      method: LogHttpMethod.patch,
      path: '/api/v1/transactions/${Uri.encodeComponent(id)}',
      pathTemplate: '/transactions/:id',
      timeout: requestTimeout,
      apiKey: apiKey,
      body: request.toJsonBody(),
      parse: (body, _) =>
          ApiTransaction.fromJson(jsonDecode(body), alreadyExisted: true),
    );
  }

  /// `POST /api/v1/transactions/:id/split`: splits a transaction into parts
  /// (Sure v0.7.6 has this route). One request, never retried here. HTTP 201 =
  /// split. HTTP 422 = Sure refuses (already split, a transfer, pending,
  /// excluded, or the amounts do not add up): the caller then reads the split
  /// with [fetchSplit] to tell "already split the way we wanted" from a real
  /// refusal.
  Future<ApiResult<ApiSplit>> createSplit(
    ServerAddress address,
    String apiKey,
    String transactionId,
    SplitRequest request,
  ) {
    return _send<ApiSplit>(
      address,
      method: LogHttpMethod.post,
      path: '/api/v1/transactions/${Uri.encodeComponent(transactionId)}/split',
      pathTemplate: '/transactions/:id/split',
      timeout: requestTimeout,
      apiKey: apiKey,
      body: request.toJsonBody(),
      parse: (body, _) => ApiSplit.fromJson(jsonDecode(body)),
    );
  }

  /// `GET /api/v1/transactions/:id/split`: the parts Sure holds. HTTP 404 is
  /// [ApiFailureKind.notFound]: the transaction is not split (or not there).
  Future<ApiResult<ApiSplit>> fetchSplit(
    ServerAddress address,
    String apiKey,
    String transactionId,
  ) {
    return _send<ApiSplit>(
      address,
      method: LogHttpMethod.get,
      path: '/api/v1/transactions/${Uri.encodeComponent(transactionId)}/split',
      pathTemplate: '/transactions/:id/split',
      timeout: requestTimeout,
      apiKey: apiKey,
      parse: (body, _) => ApiSplit.fromJson(jsonDecode(body)),
    );
  }

  /// `DELETE /api/v1/transactions/:id`. Any 2xx answer counts as deleted (the
  /// body is not read). HTTP 404 is [ApiFailureKind.notFound]: already gone.
  Future<ApiResult<bool>> deleteTransaction(
    ServerAddress address,
    String apiKey,
    String id,
  ) {
    return _send<bool>(
      address,
      method: LogHttpMethod.delete,
      path: '/api/v1/transactions/${Uri.encodeComponent(id)}',
      pathTemplate: '/transactions/:id',
      timeout: requestTimeout,
      apiKey: apiKey,
      parse: (_, _) => true,
    );
  }

  Future<ApiResult<T>> _send<T>(
    ServerAddress address, {
    required LogHttpMethod method,
    required String path,
    Map<String, Object>? query,
    required String pathTemplate,
    required Duration timeout,
    required String? apiKey,
    String? body,
    List<int>? bodyBytes,
    String contentType = 'application/json; charset=utf-8',
    required T? Function(String body, int status) parse,
    http.Client? via,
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
      if (apiKey != null) request.headers.addAll(_credentialHeaders(apiKey));
      if (body != null) {
        request.headers['Content-Type'] = contentType;
        request.body = body;
      } else if (bodyBytes != null) {
        request.headers['Content-Type'] = contentType;
        request.bodyBytes = bodyBytes;
      }

      final response = await (() async {
        final client = via ?? _transport.clientFor(address);
        final streamed = await client.send(request);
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
          final value = parse(response.body, status);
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

  /// The one place a key becomes a header: `X-Api-Key` for an API key,
  /// `Authorization: Bearer` for a login's access token ([ApiCredential]).
  static Map<String, String> _credentialHeaders(String credential) {
    if (ApiCredential.isLoginToken(credential)) {
      return {
        'Authorization': 'Bearer ${ApiCredential.loginTokenOf(credential)}',
      };
    }
    return {'X-Api-Key': credential};
  }

  static ApiFailure _failureFor(http.Response response) {
    final status = response.statusCode;
    if (status >= 300 && status < 400) {
      return ApiFailure(ApiFailureKind.redirected, statusCode: status);
    }
    final code = _errorCode(response.body);
    switch (status) {
      case 404:
        return ApiFailure(ApiFailureKind.notFound, statusCode: status);
      case 401:
        return ApiFailure(
          ApiFailureKind.unauthorized,
          statusCode: status,
          errorCode: code,
          mfaRequired: _mfaRequired(response.body),
        );
      case 403:
        return ApiFailure(
          ApiFailureKind.forbidden,
          statusCode: status,
          errorCode: code,
        );
      case 422:
        return ApiFailure(
          ApiFailureKind.rejected,
          statusCode: status,
          errorCode: code,
        );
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

  /// `mfa_required: true` in the body of a login's 401 answer.
  static bool _mfaRequired(String body) {
    try {
      final json = jsonDecode(body);
      return json is Map<String, dynamic> && json['mfa_required'] == true;
    } on FormatException {
      return false;
    }
  }

  static final RegExp _errorCodePattern = RegExp(r'^[a-z_]{1,40}$');

  /// The `error` field of Sure's JSON error answers, if it is a short code.
  static String? _errorCode(String body) {
    try {
      final json = jsonDecode(body);
      if (json is Map<String, dynamic>) {
        final code = json['error'];
        if (code is String && _errorCodePattern.hasMatch(code)) return code;
      }
    } on FormatException {
      // Not JSON: no code.
    }
    return null;
  }
}

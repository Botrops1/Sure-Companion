import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sure_companion/api/server_transport.dart';
import 'package:sure_companion/api/sure_api_client.dart';
import 'package:sure_companion/domain/server_address.dart';
import 'package:sure_companion/security/safe_logger.dart';

const testKey = 'test-key-0123456789abcdef0123456789abcdef';
const otherKey = 'other-key-fedcba9876543210fedcba9876543210';
const familyId = '11111111-2222-3333-4444-555555555555';

/// Invented certificate fingerprints for the pretend servers.
const homeCertificate =
    'D4:2B:8C:A6:3F:FD:80:A3:32:A7:91:4F:2B:65:54:EC:'
    '32:8F:2B:7C:77:E0:9C:15:DC:7D:E0:60:F7:AB:0C:F2';
const otherCertificate =
    'CE:3D:01:AE:DF:90:11:22:33:44:55:66:77:88:99:AA:'
    'BB:CC:DD:EE:FF:00:11:22:33:44:55:66:77:88:99:AA';

/// What a host with a certificate from a public authority shows a pinned
/// connection (which trusts no authority).
const publicCertificate =
    'AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:'
    'AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA:AA';

/// A pretend Sure v0.7.6 server for tests. Invented data only.
class FakeSure {
  /// Hosts that answer. Any other host fails like an unreachable server.
  final Set<String> upHosts = {};

  /// Hosts with their own certificate (plan 9.2): host → fingerprint. Hosts
  /// not listed have a certificate from a public authority. A connection
  /// that does not trust the host's certificate fails like a refused TLS
  /// handshake: the request never reaches [handle].
  final Map<String, String> ownCertificates = {};

  /// Hosts whose certificate was refused, in order. Nothing was sent to them.
  final List<String> refusedHosts = [];

  /// Does a connection to [address] trust the certificate its host shows?
  /// `null`: trusted. Otherwise the fingerprint of the refused certificate.
  String? refusedCertificate(ServerAddress address) {
    final own = ownCertificates[address.host];
    final pin = address.pin;
    if (pin == null) return own; // public authorities only
    final shown = own ?? publicCertificate;
    return shown == pin ? null : shown;
  }

  /// Keys the server accepts.
  final Set<String> validKeys = {testKey};

  // ---- Email and password login (issue #15), like `Api::V1::AuthController` ----

  /// The one user that can sign in. Invented data only.
  String loginEmail = 'tester@example.test';
  String loginPassword = 'correct horse';

  /// A two-factor code the user must send; null means the user has no MFA.
  String? mfaCode;

  /// Answer 403 to every login (a server that only allows single sign-on).
  bool localLoginDisabled = false;

  /// Access tokens the server accepts as `Authorization: Bearer`.
  final Set<String> validTokens = {};

  /// Refresh tokens the server accepts.
  final Set<String> validRefreshTokens = {};

  /// The JSON bodies of the login and refresh calls, in order.
  final List<Map<String, dynamic>> loginBodies = [];
  final List<Map<String, dynamic>> refreshBodies = [];

  /// The next `/auth/refresh` calls throw a network error.
  int failRefreshCalls = 0;

  int _nextToken = 1;

  /// The newest token pair the server handed out.
  String? lastAccessToken;
  String? lastRefreshToken;

  /// The access token expired (30 days passed); refresh tokens still work.
  void expireAccessTokens() => validTokens.clear();

  /// The bearer token of a request, if it has one.
  static String? _bearer(http.BaseRequest request) {
    final header = request.headers['Authorization'];
    if (header == null || !header.startsWith('Bearer ')) return null;
    return header.substring('Bearer '.length);
  }

  /// Sure tries `Authorization: Bearer` first, then `X-Api-Key`.
  bool authorized(http.BaseRequest request) {
    final bearer = _bearer(request);
    if (bearer != null && validTokens.contains(bearer)) return true;
    return validKeys.contains(request.headers['X-Api-Key']);
  }

  /// A key (or token) that may read but not write.
  bool readOnlyCredential(http.BaseRequest request) =>
      readOnlyKeys.contains(request.headers['X-Api-Key']);

  Map<String, dynamic> _tokenPair() {
    final n = _nextToken++;
    lastAccessToken = 'access-token-$n';
    lastRefreshToken = 'refresh-token-$n';
    validTokens.add(lastAccessToken!);
    validRefreshTokens.add(lastRefreshToken!);
    return {
      'access_token': lastAccessToken,
      'refresh_token': lastRefreshToken,
      'token_type': 'Bearer',
      'expires_in': 2592000,
      'created_at': 1767225600,
      'user': {
        'id': 'user-1',
        'email': loginEmail,
        'first_name': 'Test',
        'last_name': 'User',
        'ui_layout': 'dashboard',
        'ai_enabled': false,
      },
    };
  }

  http.Response _login(http.Request request) {
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    loginBodies.add(body);
    if (localLoginDisabled) {
      return _json({'error': 'Local login is disabled'}, 403);
    }
    if (body['email'] != loginEmail || body['password'] != loginPassword) {
      return _json({'error': 'Invalid email or password'}, 401);
    }
    final code = mfaCode;
    if (code != null) {
      final sent = body['otp_code'];
      if (sent == null) {
        return _json({
          'error': 'Two-factor authentication required',
          'mfa_required': true,
        }, 401);
      }
      if (sent != code) return _json({'error': 'Invalid OTP code'}, 401);
    }
    // A new login on a device ends that device's earlier tokens.
    validTokens.clear();
    validRefreshTokens.clear();
    return _json(_tokenPair(), 200);
  }

  http.Response _refresh(http.Request request) {
    if (failRefreshCalls > 0) {
      failRefreshCalls--;
      throw http.ClientException('connection reset');
    }
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    refreshBodies.add(body);
    final token = body['refresh_token'];
    if (token is! String || !validRefreshTokens.contains(token)) {
      return _json({'error': 'Invalid refresh token'}, 401);
    }
    // A refresh ends the old pair.
    validTokens.clear();
    validRefreshTokens.clear();
    return _json(_tokenPair(), 200);
  }

  String family = familyId;
  String familyName = 'Test Family';
  String familyLocale = 'de';

  /// The family's month start day (Sure allows 1 to 28).
  int familyMonthStartDay = 1;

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

  /// The categories the server lists, shaped like
  /// `categories/_category.json.jbuilder`.
  final List<Map<String, dynamic>> categories = [];

  /// If set, `/api/v1/categories` answers with this status.
  int? categoriesStatus;

  /// `/api/v1/categories` answers 500 for this page number only.
  int? failCategoriesPage;

  /// Adds or replaces a category. Invented data only.
  void setCategory(
    String id,
    String name, {
    String? parentId,
    String? parentName,
    String color = '#e99537',
    String icon = 'shopping-cart',
  }) {
    categories.removeWhere((c) => c['id'] == id);
    categories.add({
      'id': id,
      'name': name,
      'color': color,
      'icon': icon,
      'parent': parentId == null ? null : {'id': parentId, 'name': parentName},
      'subcategories_count': 0,
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
    });
  }

  void removeCategory(String id) =>
      categories.removeWhere((c) => c['id'] == id);

  // ---- Tags and merchants (plain JSON arrays in Sure v0.7.6) ----------------

  /// The tags the server lists, shaped like `tag_json` in
  /// `Api::V1::TagsController`.
  final List<Map<String, dynamic>> tags = [];

  /// The merchants the server lists, shaped like `merchant_json` in
  /// `Api::V1::MerchantsController`.
  final List<Map<String, dynamic>> merchants = [];

  /// If set, `/api/v1/tags` answers with this status.
  int? tagsStatus;

  /// If set, `GET /api/v1/merchants` answers with this status.
  int? merchantsStatus;

  /// If set, the next `POST /api/v1/merchants` answers with this status.
  int? merchantCreateStatus;

  /// The next `POST /api/v1/merchants` calls throw a network error.
  int failMerchantCreateCalls = 0;

  /// The names in the CSV uploads of `POST /api/v1/merchants`, in order.
  final List<String> merchantCreates = [];

  /// If set, the next `POST /api/v1/tags` answers with this status and makes
  /// nothing.
  int? tagCreateStatus;

  /// The next `POST /api/v1/tags` calls throw a network error.
  int failTagCreateCalls = 0;

  /// The names sent to `POST /api/v1/tags`, in order.
  final List<String> tagCreates = [];

  int _nextTag = 1;

  http.Response _createTag(http.Request request) {
    if (!authorized(request)) return _json({'error': 'unauthorized'}, 401);
    if (readOnlyCredential(request)) {
      return _json({'error': 'insufficient_scope'}, 403);
    }
    if (tagCreateStatus != null) {
      final status = tagCreateStatus!;
      tagCreateStatus = null;
      return _json({'error': 'x'}, status);
    }
    final tag = (jsonDecode(request.body) as Map)['tag'] as Map;
    final name = tag['name'] as String;
    tagCreates.add(name);
    // Sure 0.7.6: tag names are unique in a family, and the check is
    // case-sensitive (seen in the contract tests).
    if (tags.any((t) => t['name'] == name)) {
      return _json({
        'error': 'validation_failed',
        'errors': ['Name has already been taken'],
      }, 422);
    }
    final id = 'tag-new-${_nextTag++}';
    setTag(id, name, color: tag['color'] as String? ?? '#3b82f6');
    return _json(tags.last, 201);
  }

  /// Adds or replaces a tag. Invented data only.
  void setTag(String id, String name, {String color = '#3b82f6'}) {
    tags.removeWhere((t) => t['id'] == id);
    tags.add({
      'id': id,
      'name': name,
      'color': color,
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
    });
  }

  void removeTag(String id) => tags.removeWhere((t) => t['id'] == id);

  /// Adds or replaces a merchant. Invented data only.
  void setMerchant(String id, String name, {String type = 'FamilyMerchant'}) {
    merchants.removeWhere((m) => m['id'] == id);
    merchants.add({
      'id': id,
      'name': name,
      'type': type,
      'created_at': '2026-01-01T00:00:00Z',
      'updated_at': '2026-01-01T00:00:00Z',
    });
  }

  void removeMerchant(String id) => merchants.removeWhere((m) => m['id'] == id);

  Map<String, dynamic> _tagJson(String id) {
    final tag = tags.where((t) => t['id'] == id).firstOrNull;
    return {
      'id': id,
      'name': tag?['name'] ?? 'Tag $id',
      'color': tag?['color'] ?? '#000000',
    };
  }

  Map<String, dynamic> _merchantRef(String id) {
    final merchant = merchants.where((m) => m['id'] == id).firstOrNull;
    return {'id': id, 'name': merchant?['name'] ?? 'Test Shop'};
  }

  int _nextMerchant = 1;

  http.Response _createMerchant(http.Request request) {
    if (!authorized(request)) {
      return _json({'error': 'unauthorized'}, 401);
    }
    if (readOnlyCredential(request)) {
      return _json({'error': 'insufficient_scope'}, 403);
    }
    if (merchantCreateStatus != null) {
      final status = merchantCreateStatus!;
      merchantCreateStatus = null;
      return _json({'error': 'x'}, status);
    }
    // The multipart body: the file part holds the CSV.
    final text = utf8.decode(request.bodyBytes);
    final fileStart = text.indexOf('\r\n\r\n');
    final csv = text.substring(fileStart + 4, text.indexOf('\r\n--'));
    final lines = csv.trim().split('\r\n');
    if (lines.first != 'name') {
      return _json({'error': 'missing_column'}, 422);
    }
    final raw = lines[1];
    final name = raw.substring(1, raw.length - 1).replaceAll('""', '"');
    merchantCreates.add(name);
    if (merchants.any((m) => m['name'] == name)) {
      return _json({'imported': 0, 'skipped': 1, 'merchants': []}, 201);
    }
    final id = 'merchant-new-${_nextMerchant++}';
    setMerchant(id, name);
    return _json({
      'imported': 1,
      'skipped': 0,
      'merchants': [merchants.last],
    }, 201);
  }

  // ---- POST /api/v1/transactions -------------------------------------------

  /// Keys that only have the `read` scope (answer 403 `insufficient_scope`).
  final Set<String> readOnlyKeys = {};

  /// Accounts the user may see but not write to (Sure answers a generic 500,
  /// plan 1 Q4).
  final Set<String> unwritableAccounts = {};

  /// If set, the next create answers with this status and creates nothing.
  int? createStatus;

  /// While set, a create waits for it before the server answers. Tests use it
  /// to look at the phone while a send is still running.
  Completer<void>? gateCreate;

  /// The next create calls throw a network error before reaching the server.
  int failCreateCalls = 0;

  /// The next create calls reach the server and create the transaction, but
  /// the answer is lost (the app sees a network error).
  int loseCreateResponses = 0;

  /// The budgets the server holds (issue #18), shaped like Sure's budget
  /// views. The list leaves out `budget_categories`; the single budget has
  /// them.
  final List<Map<String, dynamic>> budgets = [];

  /// If set, the budget endpoints answer with this status.
  int? budgetsStatus;

  /// Adds a budget with the given lines (category id to cents left).
  void setBudget(
    String id,
    String startDate, {
    String currency = 'EUR',
    Map<String, int> left = const {},
    bool personal = false,
  }) {
    budgets.removeWhere((b) => b['id'] == id);
    budgets.add({
      'id': id,
      'start_date': startDate,
      'end_date': '2026-11-30',
      'name': 'November',
      'currency': currency,
      'current': true,
      'user_id': personal ? 'user-1' : null,
      'budget_categories': [
        for (final e in left.entries)
          {
            'id': 'bc-${e.key}',
            'budget_id': id,
            'currency': currency,
            'available_to_spend_cents': e.value,
            'category': {
              'id': e.key,
              'name':
                  categories
                      .where((c) => c['id'] == e.key)
                      .firstOrNull?['name'] ??
                  'x',
              'parent_id': categories
                  .where((c) => c['id'] == e.key)
                  .firstOrNull?['parent']?['id'],
            },
          },
      ],
    });
  }

  /// Transactions the server holds (as `transactions/_transaction.json.jbuilder`
  /// would show them), oldest first.
  final List<Map<String, dynamic>> transactions = [];

  /// The JSON bodies of the create calls, in order.
  List<Map<String, dynamic>> get createdBodies => [
    for (final r in requests)
      if (r.method == 'POST' && r.url.path.endsWith('/api/v1/transactions'))
        (jsonDecode(r.body) as Map<String, dynamic>)['transaction']
            as Map<String, dynamic>,
  ];

  int _nextTransaction = 1;

  http.Response _create(http.Request request) {
    if (!authorized(request)) {
      return _json({'error': 'unauthorized'}, 401);
    }
    if (readOnlyCredential(request)) {
      return _json({
        'error': 'insufficient_scope',
        'message': "This action requires the 'write' scope",
      }, 403);
    }
    if (createStatus != null) return _json({'error': 'x'}, createStatus!);
    final params =
        (jsonDecode(request.body) as Map<String, dynamic>)['transaction']
            as Map<String, dynamic>;
    final accountId = params['account_id'] as String?;
    if (accountId == null || accountId.isEmpty) {
      return _json({'error': 'validation_failed'}, 422);
    }
    final externalId = params['external_id'] as String?;
    final source = params['source'] as String?;
    if (source != null && (externalId == null || externalId.isEmpty)) {
      return _json({'error': 'validation_failed'}, 422);
    }
    final account = accounts.where((a) => a['id'] == accountId).firstOrNull;
    if (account == null || unwritableAccounts.contains(accountId)) {
      // `find` raises, the broad rescue in the controller answers 500.
      return _json({'error': 'internal_server_error'}, 500);
    }
    if (externalId != null) {
      final existing = transactions
          .where(
            (t) =>
                t['account']['id'] == accountId &&
                t['external_id'] == externalId &&
                t['source'] == (source ?? 'api'),
          )
          .firstOrNull;
      if (existing != null) return _json(existing, 200);
    }
    final name = params['name'] as String?;
    if (name == null || name.trim().isEmpty) {
      return _json({
        'error': 'validation_failed',
        'errors': ["Name can't be blank"],
      }, 422);
    }
    // Sure does `amount.to_f`, so the fake does too.
    final typed = double.parse('${params['amount']}');
    final nature = params['nature'] as String?;
    final currency = (params['currency'] as String?) ?? 'EUR';
    final digits = currency == 'JPY' ? 0 : 2;
    var factor = 1;
    for (var i = 0; i < digits; i++) {
      factor *= 10;
    }
    final cents = (typed.abs() * factor).round();
    final income = nature == 'income' || (nature == null && typed < 0);
    final categoryId = params['category_id'] as String?;
    final category = categories.where((c) => c['id'] == categoryId).firstOrNull;
    if (categoryId != null && category == null) {
      return _json({
        'error': 'validation_failed',
        'errors': ['Category must exist'],
      }, 422);
    }
    final merchantId = params['merchant_id'] as String?;
    if (merchantId != null &&
        merchants.where((m) => m['id'] == merchantId).isEmpty) {
      return _json({
        'error': 'validation_failed',
        'errors': ['Merchant must exist'],
      }, 422);
    }
    final tagIds = [for (final t in params['tag_ids'] as List? ?? []) '$t'];
    if (tagIds.any((t) => tags.where((x) => x['id'] == t).isEmpty)) {
      return _json({
        'error': 'validation_failed',
        'errors': ['Tags must exist'],
      }, 422);
    }
    final tx = <String, dynamic>{
      'id': 'tx-${_nextTransaction++}',
      'entry_id': 'entry-$_nextTransaction',
      'date': params['date'],
      'amount': income ? '-€0.00' : '€0.00',
      'amount_cents': cents,
      'signed_amount_cents': income ? cents : -cents,
      'amount_decimal': '$typed',
      'currency': currency,
      'name': name,
      'notes': null,
      'external_id': externalId,
      'source': externalId == null ? null : (source ?? 'api'),
      'user_modified': false,
      'classification': income ? 'income' : 'expense',
      'kind': 'standard',
      'excluded': false,
      'split_parent': false,
      'account': {
        'id': accountId,
        'name': account['name'],
        'account_type': 'depository',
      },
      'category': category == null
          ? null
          : {
              'id': category['id'],
              'name': category['name'],
              'color': category['color'],
              'icon': category['icon'],
            },
      'merchant': merchantId == null ? null : _merchantRef(merchantId),
      'tags': [for (final t in tagIds) _tagJson(t)],
      'transfer': null,
      'created_at': '2026-11-13T10:00:00Z',
      'updated_at': '2026-11-13T10:00:00Z',
    };
    transactions.add(tx);
    // The balance follows (in the real server a moment later, in a job).
    account['balance_cents'] =
        (account['balance_cents'] as int) + (income ? cents : -cents);
    if (loseCreateResponses > 0) {
      loseCreateResponses--;
      throw http.ClientException('connection reset after the request arrived');
    }
    return _json(tx, 201);
  }

  // ---- GET / PATCH / DELETE /api/v1/transactions ---------------------------

  /// If set, `GET /api/v1/transactions` (the list) answers with this status.
  int? listStatus;

  /// If set, list calls whose `start_date` is before this date answer 500
  /// (issue #70: only the refresh of the older months fails).
  String? listFailsBefore;

  /// The next list calls throw a network error.
  int failListCalls = 0;

  /// The list answers 500 for this page number only.
  int? failListPage;

  /// Page size used when the app asks for more than this (tests of paging).
  int? forcedListPerPage;

  /// Adds one element to the list answer that the app cannot read.
  bool addUnreadableToList = false;

  /// The next `GET /transactions/:id` calls throw a network error.
  int failGetCalls = 0;

  /// If set, the next single GET answers with this status.
  int? getStatus;

  /// If set, the next PATCH answers with this status and changes nothing.
  int? patchStatus;

  /// The next PATCH calls throw a network error before reaching the server.
  int failPatchCalls = 0;

  /// The next PATCH calls change the transaction, but the answer is lost.
  int losePatchResponses = 0;

  /// If set, the next DELETE answers with this status and deletes nothing.
  int? deleteStatus;

  /// The next DELETE calls throw a network error before reaching the server.
  int failDeleteCalls = 0;

  /// The next DELETE calls delete the transaction, but the answer is lost.
  int loseDeleteResponses = 0;

  /// Adds a transaction as if it had been made in the web app (no
  /// `external_id`). Returns its id. Invented data only.
  String addWebTransaction({
    required String accountId,
    required String date,
    required int cents,
    String name = 'Web entry',
    bool income = false,
    String? categoryId,
    String currency = 'EUR',
    String? merchantId,
    List<String> tagIds = const [],
    bool splitParent = false,
    bool transfer = false,
    String? externalId,
    String? source,
  }) {
    final account = accounts.firstWhere((a) => a['id'] == accountId);
    final category = categories.where((c) => c['id'] == categoryId).firstOrNull;
    final id = 'tx-${_nextTransaction++}';
    transactions.add({
      'id': id,
      'entry_id': 'entry-$id',
      'date': date,
      'amount': income ? '-€0.00' : '€0.00',
      'amount_cents': cents,
      'signed_amount_cents': income ? cents : -cents,
      'currency': currency,
      'name': name,
      'notes': null,
      'external_id': externalId,
      'source': source,
      'user_modified': false,
      'classification': income ? 'income' : 'expense',
      'kind': transfer ? 'funds_movement' : 'standard',
      'excluded': false,
      'split_parent': splitParent,
      'account': {
        'id': accountId,
        'name': account['name'],
        'account_type': 'depository',
      },
      'category': category == null
          ? null
          : {'id': category['id'], 'name': category['name']},
      'merchant': merchantId == null ? null : _merchantRef(merchantId),
      'tags': [for (final t in tagIds) _tagJson(t)],
      'transfer': transfer ? {'id': 'transfer-1'} : null,
      'created_at': '2026-11-13T10:00:00Z',
      'updated_at': '2026-11-13T10:00:00Z',
    });
    account['balance_cents'] =
        (account['balance_cents'] as int) + (income ? cents : -cents);
    return id;
  }

  /// Pretends Sure's automatic transfer matcher paired two transactions (plan 1
  /// question 1): both now carry a `transfer` object and the kind
  /// `funds_movement`, like in the web app after the match.
  void matchAsTransfer(String idA, String idB, {String id = 'transfer-9'}) {
    for (final tx in [transactionById(idA)!, transactionById(idB)!]) {
      tx['kind'] = 'funds_movement';
      tx['transfer'] = {'id': id};
    }
  }

  Map<String, dynamic>? transactionById(String id) =>
      transactions.where((t) => t['id'] == id).firstOrNull;

  /// Changes a transaction like a person in the web app would. Only the given
  /// fields change.
  void editOnWeb(
    String id, {
    String? date,
    int? cents,
    String? name,
    bool? income,
    String? categoryId,
    List<String>? tagIds,
    String? merchantId,
  }) {
    final tx = transactionById(id)!;
    final account = accounts.firstWhere((a) => a['id'] == tx['account']['id']);
    final oldSigned = tx['signed_amount_cents'] as int;
    if (date != null) tx['date'] = date;
    if (name != null) tx['name'] = name;
    if (cents != null) tx['amount_cents'] = cents;
    if (income != null) {
      tx['classification'] = income ? 'income' : 'expense';
    }
    final nowIncome = tx['classification'] == 'income';
    final nowCents = tx['amount_cents'] as int;
    tx['signed_amount_cents'] = nowIncome ? nowCents : -nowCents;
    account['balance_cents'] =
        (account['balance_cents'] as int) -
        oldSigned +
        (tx['signed_amount_cents'] as int);
    if (categoryId != null) {
      final category = categories.firstWhere((c) => c['id'] == categoryId);
      tx['category'] = {'id': category['id'], 'name': category['name']};
    }
    if (merchantId != null) tx['merchant'] = _merchantRef(merchantId);
    if (tagIds != null) tx['tags'] = [for (final t in tagIds) _tagJson(t)];
  }

  /// Deletes a transaction like a person in the web app would.
  void deleteOnWeb(String id) {
    final tx = transactionById(id);
    if (tx == null) return;
    final account = accounts.firstWhere((a) => a['id'] == tx['account']['id']);
    account['balance_cents'] =
        (account['balance_cents'] as int) - (tx['signed_amount_cents'] as int);
    transactions.remove(tx);
  }

  http.Response _list(http.Request request) {
    if (listStatus != null) return _json({'error': 'x'}, listStatus!);
    final failBefore = listFailsBefore;
    final listStart = request.url.queryParameters['start_date'];
    if (failBefore != null &&
        listStart != null &&
        listStart.compareTo(failBefore) < 0) {
      return _json({'error': 'x'}, 500);
    }
    if (!authorized(request)) {
      return _json({'error': 'unauthorized'}, 401);
    }
    final query = request.url.queryParametersAll;
    final wanted = query['account_ids[]'] ?? const <String>[];
    final start = request.url.queryParameters['start_date'];
    final end = request.url.queryParameters['end_date'];
    final asked = int.parse(request.url.queryParameters['per_page'] ?? '25');
    final perPage = forcedListPerPage ?? asked;
    final page = int.parse(request.url.queryParameters['page'] ?? '1');
    if (page == failListPage) return _json({'error': 'x'}, 500);
    final matching = [
      for (final t in transactions)
        if ((wanted.isEmpty || wanted.contains(t['account']['id'])) &&
            (start == null || (t['date'] as String).compareTo(start) >= 0) &&
            (end == null || (t['date'] as String).compareTo(end) <= 0))
          t,
    ]..sort((a, b) => (b['date'] as String).compareTo(a['date'] as String));
    final totalPages = matching.isEmpty
        ? 1
        : (matching.length / perPage).ceil();
    final slice = matching.skip((page - 1) * perPage).take(perPage).toList();
    return _json({
      'transactions': [
        ...slice,
        if (addUnreadableToList && page == 1) {'id': 'broken'},
      ],
      'pagination': {
        'page': page,
        'per_page': perPage,
        'total_count': matching.length,
        'total_pages': totalPages,
      },
    }, 200);
  }

  // ---- /api/v1/transactions/:id/split (Sure v0.7.6 SplitsController) ---------

  /// The next split calls throw a network error before reaching the server.
  int failSplitCalls = 0;

  /// The next split creates reach the server and split the transaction, but
  /// the answer is lost (the app sees a network error).
  int loseSplitResponses = 0;

  /// If set, the next split create answers with this status and splits nothing.
  int? splitStatus;

  /// The JSON bodies of the split creates, in order.
  List<Map<String, dynamic>> get splitBodies => [
    for (final r in requests)
      if (r.method == 'POST' && r.url.path.endsWith('/split'))
        (jsonDecode(r.body) as Map<String, dynamic>)['split']
            as Map<String, dynamic>,
  ];

  /// The parts of a split parent, as the server holds them.
  List<Map<String, dynamic>> splitChildrenOf(String parentId) => [
    for (final t in transactions)
      if (t['parent_id'] == parentId) t,
  ];

  http.Response _splitShow(Map<String, dynamic> parent, int status) {
    final children = splitChildrenOf(parent['id'] as String);
    final income = parent['classification'] == 'income';
    final cents = parent['amount_cents'] as int;
    return _json({
      'transaction_id': parent['id'],
      'amount': '€0.00',
      'amount_decimal': parent['amount_decimal'],
      'amount_cents': cents,
      'currency': parent['currency'],
      'children': [for (final c in children) c],
      'income': income,
    }, status);
  }

  /// Splits [parentId] like Sure's `Entry#split!`: the parts must add up to the
  /// parent's amount in the parent's own sign (money out is positive), every
  /// part gets the parent's account, date, currency and merchant but only the
  /// tags that were sent, and the parent becomes excluded.
  http.Response _splitCreate(http.Request request, String parentId) {
    if (!authorized(request)) return _json({'error': 'unauthorized'}, 401);
    if (readOnlyCredential(request)) {
      return _json({'error': 'insufficient_scope'}, 403);
    }
    final parent = transactionById(parentId);
    if (parent == null) return _json({'error': 'not_found'}, 404);
    if (splitStatus != null) {
      final status = splitStatus!;
      splitStatus = null;
      return _json({'error': 'validation_failed'}, status);
    }
    http.Response refuse(String message) => _json({
      'error': 'validation_failed',
      'message': message,
      'errors': [message],
    }, 422);
    if (parent['transfer'] != null) {
      return refuse('Transaction cannot be split');
    }
    if (parent['split_parent'] == true) {
      return refuse('Transaction cannot be split');
    }
    if (parent['excluded'] == true) {
      return refuse('Transaction cannot be split');
    }
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    final splits =
        ((body['split'] as Map<String, dynamic>?)?['splits'] as List?) ??
        const [];
    if (splits.isEmpty) return refuse('splits must be a non-empty array');

    // Exact decimal sums in tenths of cents are enough for the tests: the fake
    // reads the text as an integer of minor units.
    int units(String text) {
      final negative = text.startsWith('-');
      final clean = text.replaceFirst('-', '');
      final parts = clean.split('.');
      final fraction = (parts.length > 1 ? parts[1] : '').padRight(2, '0');
      final value = int.parse('${parts[0]}${fraction.substring(0, 2)}');
      return negative ? -value : value;
    }

    final parentIncome = parent['classification'] == 'income';
    final parentSigned = parentIncome
        ? -(parent['amount_cents'] as int)
        : (parent['amount_cents'] as int);
    var total = 0;
    for (final raw in splits) {
      total += units('${(raw as Map<String, dynamic>)['amount']}');
    }
    if (total != parentSigned) {
      return refuse('Split amounts must sum to parent amount');
    }
    final created = <Map<String, dynamic>>[];
    for (final raw in splits) {
      final part = raw as Map<String, dynamic>;
      final signed = units('${part['amount']}');
      final categoryId = part['category_id'] as String?;
      final category = categories
          .where((c) => c['id'] == categoryId)
          .firstOrNull;
      if (categoryId != null && category == null) {
        return refuse('Unknown category: $categoryId');
      }
      final tagIds = [for (final t in part['tag_ids'] as List? ?? []) '$t'];
      if (tagIds.any((t) => tags.where((x) => x['id'] == t).isEmpty)) {
        return refuse('Unknown tag');
      }
      final partIncome = signed < 0;
      created.add({
        ...parent,
        'id': 'tx-${_nextTransaction++}',
        'entry_id': 'entry-$_nextTransaction',
        'parent_id': parentId,
        'amount_cents': signed.abs(),
        'signed_amount_cents': partIncome ? signed.abs() : -signed.abs(),
        'amount_decimal': '${part['amount']}',
        'classification': partIncome ? 'income' : 'expense',
        'external_id': null,
        'source': null,
        'excluded': false,
        'split_parent': false,
        'category': category == null
            ? null
            : {
                'id': category['id'],
                'name': category['name'],
                'color': category['color'],
                'icon': category['icon'],
              },
        'tags': [for (final t in tagIds) _tagJson(t)],
      });
    }
    transactions.addAll(created);
    parent['excluded'] = true;
    parent['split_parent'] = true;
    if (loseSplitResponses > 0) {
      loseSplitResponses--;
      throw http.ClientException('connection reset after the request arrived');
    }
    return _splitShow(parent, 201);
  }

  /// A person splits [id] in the web app: [parts] are (category id, cents) in
  /// the transaction's own direction.
  void splitOnWeb(String id, List<(String, int)> parts) {
    final parent = transactionById(id)!;
    final income = parent['classification'] == 'income';
    parent['excluded'] = true;
    parent['split_parent'] = true;
    for (final (categoryId, cents) in parts) {
      final category = categories.firstWhere((c) => c['id'] == categoryId);
      transactions.add({
        ...parent,
        'id': 'tx-${_nextTransaction++}',
        'parent_id': id,
        'amount_cents': cents,
        'signed_amount_cents': income ? cents : -cents,
        'external_id': null,
        'source': null,
        'excluded': false,
        'split_parent': false,
        'category': {'id': category['id'], 'name': category['name']},
        'tags': <Map<String, dynamic>>[],
      });
    }
  }

  http.Response _single(http.Request request, String id) {
    if (!authorized(request)) {
      return _json({'error': 'unauthorized'}, 401);
    }
    if (getStatus != null) {
      final status = getStatus!;
      getStatus = null;
      return _json({'error': 'x'}, status);
    }
    final tx = transactionById(id);
    if (tx == null) return _json({'error': 'not_found'}, 404);
    return _json(tx, 200);
  }

  http.Response _patch(http.Request request, String id) {
    if (!authorized(request)) {
      return _json({'error': 'unauthorized'}, 401);
    }
    if (readOnlyCredential(request)) {
      return _json({'error': 'insufficient_scope'}, 403);
    }
    if (patchStatus != null) {
      final status = patchStatus!;
      patchStatus = null;
      return _json({'error': 'x'}, status);
    }
    final tx = transactionById(id);
    if (tx == null) return _json({'error': 'not_found'}, 404);
    final accountId = tx['account']['id'] as String;
    if (unwritableAccounts.contains(accountId)) {
      return _json({'error': 'internal_server_error'}, 500);
    }
    final params =
        (jsonDecode(request.body) as Map<String, dynamic>)['transaction']
            as Map<String, dynamic>;
    final name = params['name'] as String?;
    if (params.containsKey('name') && (name == null || name.trim().isEmpty)) {
      return _json({
        'error': 'validation_failed',
        'errors': ["Name can't be blank"],
      }, 422);
    }
    final categoryId = params['category_id'] as String?;
    if (categoryId != null &&
        categories.where((c) => c['id'] == categoryId).isEmpty) {
      return _json({
        'error': 'validation_failed',
        'errors': ['Category must exist'],
      }, 422);
    }
    final merchantId = params['merchant_id'] as String?;
    if (merchantId != null &&
        merchants.where((m) => m['id'] == merchantId).isEmpty) {
      return _json({
        'error': 'validation_failed',
        'errors': ['Merchant must exist'],
      }, 422);
    }
    final patchedTags = params.containsKey('tag_ids')
        ? [for (final t in params['tag_ids'] as List? ?? []) '$t']
        : null;
    if (patchedTags != null &&
        patchedTags.any((t) => tags.where((x) => x['id'] == t).isEmpty)) {
      return _json({
        'error': 'validation_failed',
        'errors': ['Tags must exist'],
      }, 422);
    }
    final account = accounts.firstWhere((a) => a['id'] == accountId);
    final oldSigned = tx['signed_amount_cents'] as int;
    if (params.containsKey('date')) tx['date'] = params['date'];
    if (name != null) tx['name'] = name;
    final currency = (params['currency'] as String?) ?? tx['currency'];
    tx['currency'] = currency;
    if (params.containsKey('amount')) {
      final typed = double.parse('${params['amount']}');
      final digits = currency == 'JPY' ? 0 : 2;
      var factor = 1;
      for (var i = 0; i < digits; i++) {
        factor *= 10;
      }
      tx['amount_cents'] = (typed.abs() * factor).round();
    }
    final nature = params['nature'] as String?;
    if (nature != null) {
      tx['classification'] = nature == 'income' ? 'income' : 'expense';
    }
    final income = tx['classification'] == 'income';
    final cents = tx['amount_cents'] as int;
    tx['signed_amount_cents'] = income ? cents : -cents;
    if (categoryId != null) {
      final category = categories.firstWhere((c) => c['id'] == categoryId);
      tx['category'] = {'id': category['id'], 'name': category['name']};
    }
    // Sure ignores a blank merchant, and replaces tags only when sent.
    if (merchantId != null) tx['merchant'] = _merchantRef(merchantId);
    if (patchedTags != null) {
      tx['tags'] = [for (final t in patchedTags) _tagJson(t)];
    }
    account['balance_cents'] =
        (account['balance_cents'] as int) -
        oldSigned +
        (tx['signed_amount_cents'] as int);
    if (losePatchResponses > 0) {
      losePatchResponses--;
      throw http.ClientException('connection reset after the request arrived');
    }
    return _json(tx, 200);
  }

  http.Response _delete(http.Request request, String id) {
    if (!authorized(request)) {
      return _json({'error': 'unauthorized'}, 401);
    }
    if (readOnlyCredential(request)) {
      return _json({'error': 'insufficient_scope'}, 403);
    }
    if (deleteStatus != null) {
      final status = deleteStatus!;
      deleteStatus = null;
      return _json({'error': 'x'}, status);
    }
    final tx = transactionById(id);
    if (tx == null) return _json({'error': 'not_found'}, 404);
    if (unwritableAccounts.contains(tx['account']['id'])) {
      return _json({'error': 'internal_server_error'}, 500);
    }
    deleteOnWeb(id);
    if (loseDeleteResponses > 0) {
      loseDeleteResponses--;
      throw http.ClientException('connection reset after the request arrived');
    }
    return _json({'message': 'Transaction deleted successfully'}, 200);
  }

  List<http.Request> get listCalls => requests
      .where(
        (r) => r.method == 'GET' && r.url.path.endsWith('/api/v1/transactions'),
      )
      .toList();
  List<http.Request> _callsOf(String method) => requests
      .where(
        (r) =>
            r.method == method &&
            RegExp(r'/api/v1/transactions/[^/]+$').hasMatch(r.url.path),
      )
      .toList();
  List<http.Request> get getOneCalls => _callsOf('GET');
  List<http.Request> get patchCalls => _callsOf('PATCH');
  List<http.Request> get deleteCalls => _callsOf('DELETE');

  /// The JSON bodies of the PATCH calls, in order.
  List<Map<String, dynamic>> get patchedBodies => [
    for (final r in patchCalls)
      (jsonDecode(r.body) as Map<String, dynamic>)['transaction']
          as Map<String, dynamic>,
  ];

  http.Response _json(Object body, int status) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );

  final List<http.Request> requests = [];

  List<String> get hostsAsked => [for (final r in requests) r.url.host];
  List<http.Request> get familyCalls =>
      requests.where((r) => r.url.path.endsWith('/family_settings')).toList();
  List<http.Request> get accountsCalls =>
      requests.where((r) => r.url.path.endsWith('/api/v1/accounts')).toList();
  List<http.Request> get tagsCalls =>
      requests.where((r) => r.url.path.endsWith('/api/v1/tags')).toList();
  List<http.Request> get merchantListCalls => requests
      .where(
        (r) => r.method == 'GET' && r.url.path.endsWith('/api/v1/merchants'),
      )
      .toList();
  List<http.Request> get categoriesCalls =>
      requests.where((r) => r.url.path.endsWith('/api/v1/categories')).toList();
  List<http.Request> get createCalls => requests
      .where(
        (r) =>
            r.method == 'POST' && r.url.path.endsWith('/api/v1/transactions'),
      )
      .toList();

  Future<http.Response> handle(http.Request request) async {
    requests.add(request);
    if (!upHosts.contains(request.url.host)) {
      throw http.ClientException('unreachable');
    }
    final path = request.url.path;
    if (path.endsWith('/up')) return http.Response('OK', 200);
    if (path.endsWith('/api/v1/auth/login') && request.method == 'POST') {
      return _login(request);
    }
    if (path.endsWith('/api/v1/auth/refresh') && request.method == 'POST') {
      return _refresh(request);
    }
    if (path.endsWith('/api/v1/family_settings')) {
      if (failFamilyCalls > 0) {
        failFamilyCalls--;
        throw http.ClientException('connection reset');
      }
      if (familyStatus != null) return http.Response('{}', familyStatus!);
      if (!authorized(request)) {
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
          'month_start_day': familyMonthStartDay,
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
      if (!authorized(request)) {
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
    if (path.endsWith('/api/v1/categories')) {
      if (categoriesStatus != null) {
        return http.Response('{}', categoriesStatus!);
      }
      if (!authorized(request)) {
        return http.Response('{"error":"unauthorized"}', 401);
      }
      final perPage = int.parse(
        request.url.queryParameters['per_page'] ?? '25',
      );
      final page = int.parse(request.url.queryParameters['page'] ?? '1');
      if (page == failCategoriesPage) return http.Response('{}', 500);
      final totalPages = categories.isEmpty
          ? 1
          : (categories.length / perPage).ceil();
      final slice = categories
          .skip((page - 1) * perPage)
          .take(perPage)
          .toList();
      return _json({
        'categories': slice,
        'pagination': {
          'page': page,
          'per_page': perPage,
          'total_count': categories.length,
          'total_pages': totalPages,
        },
      }, 200);
    }
    if (path.endsWith('/api/v1/tags')) {
      if (request.method == 'POST') {
        if (failTagCreateCalls > 0) {
          failTagCreateCalls--;
          throw http.ClientException('connection reset');
        }
        return _createTag(request);
      }
      if (tagsStatus != null) return http.Response('{}', tagsStatus!);
      if (!authorized(request)) {
        return http.Response('{"error":"unauthorized"}', 401);
      }
      return _json(tags, 200);
    }
    if (path.endsWith('/api/v1/merchants')) {
      if (request.method == 'POST') {
        if (failMerchantCreateCalls > 0) {
          failMerchantCreateCalls--;
          throw http.ClientException('connection reset');
        }
        return _createMerchant(request);
      }
      if (merchantsStatus != null) {
        return http.Response('{}', merchantsStatus!);
      }
      if (!authorized(request)) {
        return http.Response('{"error":"unauthorized"}', 401);
      }
      return _json(merchants, 200);
    }
    if (path.endsWith('/api/v1/budgets') && request.method == 'GET') {
      if (budgetsStatus != null) return _json({'error': 'x'}, budgetsStatus!);
      return _json({
        'budgets': [
          for (final b in budgets)
            {
              for (final e in b.entries)
                if (e.key != 'budget_categories') e.key: e.value,
            },
        ],
        'pagination': {
          'page': 1,
          'per_page': 100,
          'total_count': budgets.length,
          'total_pages': 1,
        },
      }, 200);
    }
    final budget = RegExp(r'/api/v1/budgets/([^/]+)$').firstMatch(path);
    if (budget != null && request.method == 'GET') {
      if (budgetsStatus != null) return _json({'error': 'x'}, budgetsStatus!);
      final found = budgets
          .where((b) => b['id'] == Uri.decodeComponent(budget.group(1)!))
          .firstOrNull;
      return found == null ? _json({'error': 'x'}, 404) : _json(found, 200);
    }
    if (path.endsWith('/api/v1/transactions') && request.method == 'GET') {
      if (failListCalls > 0) {
        failListCalls--;
        throw http.ClientException('connection reset');
      }
      return _list(request);
    }
    final split = RegExp(r'/api/v1/transactions/([^/]+)/split$')
        .firstMatch(path);
    if (split != null) {
      final id = Uri.decodeComponent(split.group(1)!);
      if (failSplitCalls > 0 && request.method == 'POST') {
        failSplitCalls--;
        throw http.ClientException('connection reset');
      }
      if (request.method == 'POST') return _splitCreate(request, id);
      if (request.method == 'GET') {
        if (!authorized(request)) return _json({'error': 'unauthorized'}, 401);
        final parent = transactionById(id);
        if (parent == null || parent['split_parent'] != true) {
          return _json({
            'error': 'not_found',
            'message': 'Transaction is not split',
          }, 404);
        }
        return _splitShow(parent, 200);
      }
    }
    final one = RegExp(r'/api/v1/transactions/([^/]+)$').firstMatch(path);
    if (one != null) {
      final id = Uri.decodeComponent(one.group(1)!);
      switch (request.method) {
        case 'GET':
          if (failGetCalls > 0) {
            failGetCalls--;
            throw http.ClientException('connection reset');
          }
          return _single(request, id);
        case 'PATCH':
          if (failPatchCalls > 0) {
            failPatchCalls--;
            throw http.ClientException('connection reset');
          }
          return _patch(request, id);
        case 'DELETE':
          if (failDeleteCalls > 0) {
            failDeleteCalls--;
            throw http.ClientException('connection reset');
          }
          return _delete(request, id);
      }
    }
    if (path.endsWith('/api/v1/transactions') && request.method == 'POST') {
      if (failCreateCalls > 0) {
        failCreateCalls--;
        throw http.ClientException('connection reset');
      }
      final gate = gateCreate;
      if (gate != null) await gate.future;
      return _create(request);
    }
    return http.Response('', 404);
  }

  SureApiClient client({SafeLogger? logger}) => SureApiClient(
    transport: _FakeTransport(this),
    logger: logger ?? SafeLogger(),
  );
}

/// Like [IoServerTransport], with [FakeSure.ownCertificates] in place of real
/// TLS.
class _FakeTransport implements ServerTransport {
  _FakeTransport(this._sure);

  final FakeSure _sure;

  http.Client _client(ServerAddress address, void Function(String) onRefused) =>
      MockClient((request) async {
        final refused = _sure.refusedCertificate(address);
        if (refused != null) {
          _sure.refusedHosts.add(address.host);
          onRefused(refused);
          throw http.ClientException('certificate refused');
        }
        return _sure.handle(request);
      });

  @override
  http.Client clientFor(ServerAddress address) => _client(address, (_) {});

  @override
  ProbeConnection openProbe(ServerAddress address) {
    String? refused;
    final client = _client(address, (fingerprint) => refused = fingerprint);
    return ProbeConnection(client, () => refused, () {});
  }
}

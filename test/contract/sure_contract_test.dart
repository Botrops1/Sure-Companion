// Contract tests: the app's real API client against a REAL Sure server (issue
// #23). They run only in the "Contract tests" GitHub workflow, which starts a
// throw-away Sure v0.7.6 in Docker and sets the two variables below. In a normal
// `flutter test` they are skipped, so they cannot touch any server by accident.
//
//   SURE_CONTRACT_URL  https://127.0.0.1:8443: Caddy in front of Sure, set up like
//                      docs/lan-https-setup.md (its own certificate, made in CI)
//   SURE_CONTRACT_PIN  that certificate's SHA-256 fingerprint (openssl output)
//   SURE_CONTRACT_KEY  a read_write API key of the throw-away user
//
// All data is invented. Nothing here may ever be pointed at a real server.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/api_result.dart';
import 'package:sure_companion/api/api_transaction.dart';
import 'package:sure_companion/api/server_transport.dart';
import 'package:sure_companion/api/sure_api_client.dart';
import 'package:sure_companion/domain/server_address.dart';

const _accountName = 'Contract Test Account';
const _categoryName = 'Contract Food';
const _secondCategoryName = 'Contract Home';

void main() {
  final url = Platform.environment['SURE_CONTRACT_URL'];
  final key = Platform.environment['SURE_CONTRACT_KEY'];
  final pin = ServerAddress.normalisePin(
    Platform.environment['SURE_CONTRACT_PIN'],
  );
  final enabled =
      url != null &&
      url.isNotEmpty &&
      key != null &&
      key.isNotEmpty &&
      pin != null;
  final skip = enabled
      ? null
      : 'Set SURE_CONTRACT_URL, SURE_CONTRACT_PIN and SURE_CONTRACT_KEY '
            '(see the Contract tests workflow).';

  late ServerAddress address;
  late SureApiClient client;
  late String accountId;
  late String categoryId;
  String? secondCategoryId;
  var counter = 0;
  // A fresh id per run, so a second run on the same server does not collide.
  final run = DateTime.now().millisecondsSinceEpoch.toRadixString(16);
  String externalId() => 'contract-$run-${counter++}';

  T ok<T>(ApiResult<T> result) {
    if (result is ApiOk<T>) return result.value;
    final failure = (result as ApiErr<T>).failure;
    fail(
      'Expected success, got ${failure.kind.name} '
      '(status ${failure.statusCode}, code ${failure.errorCode})',
    );
  }

  setUpAll(() async {
    if (!enabled) return;
    final check = ServerAddress.parse(url);
    expect(check.isOk, isTrue, reason: 'SURE_CONTRACT_URL must be https');
    // The real connection code of the app, trusting only the CI certificate.
    address = check.address!.withPin(pin);
    client = SureApiClient(transport: IoServerTransport());
    final accounts = ok(await client.fetchAccounts(address, key));
    accountId = accounts.firstWhere((a) => a.name == _accountName).id;
    final categories = ok(await client.fetchCategories(address, key));
    categoryId = categories.firstWhere((c) => c.name == _categoryName).id;
    secondCategoryId = categories
        .where((c) => c.name == _secondCategoryName)
        .firstOrNull
        ?.id;
  });

  NewTransactionRequest newRequest(
    String externalId, {
    bool income = false,
    String amount = '12.50',
  }) => NewTransactionRequest(
    accountId: accountId,
    externalId: externalId,
    date: '2026-11-01',
    amountText: amount,
    currency: 'EUR',
    income: income,
    name: 'Contract test entry',
    categoryId: categoryId,
  );

  test('health check answers without a key', () async {
    expect((await client.probe(address)).isReachable, isTrue);
  }, skip: skip);

  // The home-server setup of docs/lan-https-setup.md, through real Caddy.
  test(
    'without the pin, the certificate is refused with its fingerprint',
    () async {
      final result = await client.probe(address.withPin(null));
      expect(result.outcome, ProbeOutcome.untrustedCertificate);
      expect(result.fingerprint, pin, reason: 'same as openssl prints');
    },
    skip: skip,
  );

  test('a wrong pin is refused, and no key is sent through it', () async {
    final wrong = address.withPin('00' * 32);
    final result = await client.probe(wrong);
    expect(result.outcome, ProbeOutcome.untrustedCertificate);
    expect(result.fingerprint, pin);
    final family = await client.fetchFamilySettings(wrong, key!);
    expect((family as ApiErr).failure.kind, ApiFailureKind.network);
  }, skip: skip);

  test('a wrong key is unauthorized', () async {
    final result = await client.fetchFamilySettings(address, 'not-a-key');
    expect((result as ApiErr).failure.kind, ApiFailureKind.unauthorized);
  }, skip: skip);

  test('family settings parse', () async {
    final settings = ok(await client.fetchFamilySettings(address, key!));
    expect(settings.id, isNotEmpty);
  }, skip: skip);

  test(
    'accounts: the test account is listed with its currency and type',
    () async {
      final accounts = ok(await client.fetchAccounts(address, key!));
      final account = accounts.firstWhere((a) => a.name == _accountName);
      expect(account.currency, 'EUR');
      expect(account.accountType, 'depository');
    },
    skip: skip,
  );

  test('categories, tags and merchants lists parse', () async {
    expect(
      ok(await client.fetchCategories(address, key!)).map((c) => c.name),
      contains(_categoryName),
    );
    ok(await client.fetchTags(address, key));
    ok(await client.fetchMerchants(address, key));
  }, skip: skip);

  // Split by category: one transaction, parts that carry the categories. Proves
  // the request shape, the answer, that a second split is refused and that parts
  // which do not add up are refused (checked against Sure's source before; this is
  // the first time against a real server).
  test('split a transaction between two categories', () async {
    expect(
      secondCategoryId,
      isNotNull,
      reason: 'seed.rb makes $_secondCategoryName',
    );
    final created = ok(
      await client.createTransaction(
        address,
        key!,
        newRequest(externalId(), amount: '10.00'),
      ),
    );
    final request = SplitRequest(
      parts: [
        (amountText: '6.50', categoryId: categoryId),
        (amountText: '3.50', categoryId: secondCategoryId!),
      ],
    );
    final split = ok(
      await client.createSplit(address, key, created.id, request),
    );
    expect(split.parts.map((p) => p.amountCents), unorderedEquals([650, 350]));
    expect(split.parts.map((p) => p.categoryId).toSet(), {
      categoryId,
      secondCategoryId,
    });

    final read = ok(await client.fetchSplit(address, key, created.id));
    expect(read.parts, hasLength(2));

    // The same transaction cannot be split again.
    final again = await client.createSplit(address, key, created.id, request);
    expect((again as ApiErr).failure.kind, ApiFailureKind.rejected);
    ok(await client.deleteTransaction(address, key, created.id));
  }, skip: skip);

  test(
    'a split whose parts do not add up is refused and changes nothing',
    () async {
      expect(secondCategoryId, isNotNull);
      final created = ok(
        await client.createTransaction(
          address,
          key!,
          newRequest(externalId(), amount: '10.00'),
        ),
      );
      final wrong = await client.createSplit(
        address,
        key,
        created.id,
        SplitRequest(
          parts: [
            (amountText: '6.00', categoryId: categoryId),
            (amountText: '3.00', categoryId: secondCategoryId!),
          ],
        ),
      );
      expect((wrong as ApiErr).failure.kind, ApiFailureKind.rejected);
      final read = await client.fetchSplit(address, key, created.id);
      expect((read as ApiErr).failure.kind, ApiFailureKind.notFound);
      ok(await client.deleteTransaction(address, key, created.id));
    },
    skip: skip,
  );

  // Issue #61: the app makes tags itself. Proves the request shape and the
  // answer, that Sure's name check is case-sensitive (checked in CI on
  // 2026-11-26: a name that differs only in case is accepted), and that the very
  // same name is refused (the app then looks the name up in the list instead of
  // making a copy).
  test(
    'create a tag; the same name again is refused; the tag is listed',
    () async {
      final name = 'Contract Tag $run';
      final created = ok(
        await client.createTag(address, key!, name, '#4da568'),
      );
      expect(created.id, isNotEmpty);
      expect(created.name, name);
      expect(created.color, '#4da568');

      final again = await client.createTag(address, key, name, '#4da568');
      expect((again as ApiErr).failure.kind, ApiFailureKind.rejected);

      final listed = ok(await client.fetchTags(address, key));
      expect(listed.where((t) => t.name == name), hasLength(1));
      expect(listed.firstWhere((t) => t.name == name).id, created.id);
    },
    skip: skip,
  );

  test('a tag name that differs only in case is a different tag', () async {
    final name = 'Contract Case $run';
    final first = ok(await client.createTag(address, key!, name, '#4da568'));
    final second = ok(
      await client.createTag(address, key, name.toUpperCase(), '#4da568'),
    );
    expect(second.id, isNot(first.id));
  }, skip: skip);

  test(
    'create an expense: amount as text, nature, source, external_id',
    () async {
      final id = externalId();
      final created = ok(
        await client.createTransaction(address, key!, newRequest(id)),
      );
      expect(created.alreadyExisted, isFalse);
      expect(created.amountCents, 1250);
      expect(created.income, isFalse);
      expect(created.currency, 'EUR');
      expect(created.accountId, accountId);
      expect(created.externalId, id);
      expect(created.source, NewTransactionRequest.source);
      ok(await client.deleteTransaction(address, key, created.id));
    },
    skip: skip,
  );

  test('create an income: nature income comes back as income', () async {
    final created = ok(
      await client.createTransaction(
        address,
        key!,
        newRequest(externalId(), income: true, amount: '3.05'),
      ),
    );
    expect(created.income, isTrue);
    expect(created.amountCents, 305);
    ok(await client.deleteTransaction(address, key, created.id));
  }, skip: skip);

  test(
    'the same external_id twice gives the same transaction (HTTP 200)',
    () async {
      final id = externalId();
      final first = ok(
        await client.createTransaction(address, key!, newRequest(id)),
      );
      final second = ok(
        await client.createTransaction(address, key, newRequest(id)),
      );
      expect(first.alreadyExisted, isFalse);
      expect(second.alreadyExisted, isTrue);
      expect(second.id, first.id);
      ok(await client.deleteTransaction(address, key, first.id));
    },
    skip: skip,
  );

  test('patch, read back, delete, then 404', () async {
    final created = ok(
      await client.createTransaction(address, key!, newRequest(externalId())),
    );
    final patched = ok(
      await client.updateTransaction(
        address,
        key,
        created.id,
        UpdateTransactionRequest(
          date: '2026-11-02',
          amountText: '20.00',
          currency: 'EUR',
          income: false,
          name: 'Contract test entry, changed',
          categoryId: categoryId,
        ),
      ),
    );
    expect(patched.amountCents, 2000);
    expect(patched.date, '2026-11-02');
    expect(patched.name, 'Contract test entry, changed');

    final read = ok(await client.fetchTransaction(address, key, created.id));
    expect(read.amountCents, 2000);
    expect(read.externalId, created.externalId);

    ok(await client.deleteTransaction(address, key, created.id));
    final gone = await client.fetchTransaction(address, key, created.id);
    expect((gone as ApiErr).failure.kind, ApiFailureKind.notFound);
    final again = await client.deleteTransaction(address, key, created.id);
    expect((again as ApiErr).failure.kind, ApiFailureKind.notFound);
  }, skip: skip);

  test(
    'a source without external_id is refused with validation_failed',
    () async {
      // Sure answers 422 "Source requires external_id". The app always sends both;
      // this pins the rule the plan relies on (6.4).
      // A raw request, through the same pinned connection as the app.
      final response = await IoServerTransport()
          .clientFor(address)
          .post(
            address.resolve('/api/v1/transactions'),
            headers: {'X-Api-Key': key!, 'Content-Type': 'application/json'},
            body:
                '{"transaction":{"account_id":"$accountId","date":"2026-11-01",'
                '"amount":"1.00","currency":"EUR","nature":"expense",'
                '"name":"Contract test entry","source":"sure_companion"}}',
          );
      expect(response.statusCode, 422);
    },
    skip: skip,
  );
}

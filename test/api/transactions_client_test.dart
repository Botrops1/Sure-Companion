import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/api_result.dart';
import 'package:sure_companion/api/api_transaction.dart';
import 'package:sure_companion/domain/server_address.dart';
import 'package:sure_companion/security/safe_logger.dart';

import '../support/fake_sure.dart';

ServerAddress get address => ServerAddress.parse(
  'https://sure.example.ts.net',
  allowUnencrypted: false,
).address!;

NewTransactionRequest request({
  String id = 'aaaaaaaa-0000-4000-8000-000000000001',
  bool income = false,
  String? categoryId = 'cat-food',
  String amount = '12.50',
}) => NewTransactionRequest(
  accountId: 'acc-1',
  externalId: id,
  date: '2026-11-13',
  amountText: amount,
  currency: 'EUR',
  income: income,
  name: 'Bread',
  categoryId: categoryId,
);

ApiFailure failureOf(ApiResult<Object?> result) => (result as ApiErr).failure;

void main() {
  late FakeSure sure;
  late SafeLogger log;
  setUp(() {
    sure = FakeSure()..upHosts.add('sure.example.ts.net');
    sure.setAccount('acc-1', 'Test Wallet', cents: 10000);
    sure.setCategory('cat-food', 'Food');
    log = SafeLogger();
  });

  group('createTransaction', () {
    test(
      'sends everything Sure needs, as JSON, with the key in the header',
      () async {
        final result = await sure
            .client(logger: log)
            .createTransaction(address, testKey, request());
        expect(result, isA<ApiOk<ApiTransaction>>());

        final call = sure.createCalls.single;
        expect(call.url.path, '/api/v1/transactions');
        expect(call.headers['X-Api-Key'], testKey);
        expect(call.headers['Content-Type'], startsWith('application/json'));
        expect(sure.createdBodies.single, {
          'account_id': 'acc-1',
          'date': '2026-11-13',
          // Text, not a JSON number: no double on the way.
          'amount': '12.50',
          'currency': 'EUR',
          'nature': 'expense',
          'name': 'Bread',
          'category_id': 'cat-food',
          // Always sent, also empty (M6).
          'tag_ids': <String>[],
          'external_id': 'aaaaaaaa-0000-4000-8000-000000000001',
          'source': 'sure_companion',
        });
      },
    );

    test('income is sent with nature income and a positive amount', () async {
      await sure
          .client(logger: log)
          .createTransaction(address, testKey, request(income: true));
      expect(sure.createdBodies.single['nature'], 'income');
      expect(sure.createdBodies.single['amount'], '12.50');
    });

    test('201 gives the new transaction', () async {
      final result =
          await sure
                  .client(logger: log)
                  .createTransaction(address, testKey, request())
              as ApiOk<ApiTransaction>;
      final tx = result.value;
      expect(tx.alreadyExisted, isFalse);
      expect(tx.amountCents, 1250);
      expect(tx.income, isFalse);
      expect(tx.accountId, 'acc-1');
      expect(tx.categoryId, 'cat-food');
      expect(tx.date, '2026-11-13');
      expect(tx.toSnapshot()['amount_cents'], 1250);
    });

    test(
      'the same external_id again gives 200 and the same transaction',
      () async {
        final client = sure.client(logger: log);
        final first = await client.createTransaction(
          address,
          testKey,
          request(),
        ) as ApiOk<ApiTransaction>;
        final second = await client.createTransaction(
          address,
          testKey,
          request(),
        ) as ApiOk<ApiTransaction>;
        expect(second.value.alreadyExisted, isTrue);
        expect(second.value.id, first.value.id);
        expect(sure.transactions, hasLength(1));
      },
    );

    test(
      '401, 403, 422 and 500 are told apart; the error code is kept',
      () async {
        final client = sure.client(logger: log);

        var r = await client.createTransaction(address, otherKey, request());
        expect((r as ApiErr).failure.kind, ApiFailureKind.unauthorized);

        sure.validKeys.add(otherKey);
        sure.readOnlyKeys.add(otherKey);
        r = await client.createTransaction(address, otherKey, request());
        expect((r as ApiErr).failure.kind, ApiFailureKind.forbidden);
        expect(failureOf(r).errorCode, 'insufficient_scope');

        r = await client.createTransaction(
          address,
          testKey,
          request(categoryId: 'does-not-exist'),
        );
        expect((r as ApiErr).failure.kind, ApiFailureKind.rejected);
        expect(failureOf(r).errorCode, 'validation_failed');

        sure.unwritableAccounts.add('acc-1');
        r = await client.createTransaction(address, testKey, request());
        expect(failureOf(r).kind, ApiFailureKind.serverError);
        expect(sure.transactions, isEmpty);
      },
    );

    test('a network failure is reported as network, not thrown', () async {
      sure.failCreateCalls = 1;
      final r = await sure
          .client(logger: log)
          .createTransaction(address, testKey, request());
      expect(failureOf(r).kind, ApiFailureKind.network);
    });

    test('an answer that is not a transaction is "unexpected"', () async {
      sure.createStatus = 200;
      final r = await sure
          .client(logger: log)
          .createTransaction(address, testKey, request());
      expect(failureOf(r).kind, ApiFailureKind.unexpected);
    });

    test('logs the method, the path template and the status only', () async {
      await sure
          .client(logger: log)
          .createTransaction(address, testKey, request());
      final line = log.entries.single.format();
      expect(line, contains('POST /transactions status=201'));
      for (final secret in ['12.50', 'Bread', testKey, 'acc-1', 'cat-food']) {
        expect(line, isNot(contains(secret)));
      }
    });
  });

  group('fetchCategories', () {
    test('reads all pages with the parent', () async {
      sure.setCategory(
        'cat-bread',
        'Bread',
        parentId: 'cat-food',
        parentName: 'Food',
      );
      for (var i = 0; i < 120; i++) {
        sure.setCategory('c$i', 'Category $i');
      }
      final result =
          await sure.client(logger: log).fetchCategories(address, testKey)
              as ApiOk;
      expect(result.value, hasLength(122));
      expect(sure.categoriesCalls, hasLength(2));
      final bread = result.value.firstWhere((c) => c.id == 'cat-bread');
      expect(bread.parentId, 'cat-food');
      expect(bread.parentName, 'Food');
      expect(bread.icon, 'shopping-cart');
      expect(bread.color, '#e99537');
    });

    test('a failing second page gives no partial list', () async {
      for (var i = 0; i < 120; i++) {
        sure.setCategory('c$i', 'Category $i');
      }
      sure.failCategoriesPage = 2;
      final result = await sure
          .client(logger: log)
          .fetchCategories(address, testKey);
      expect(result, isA<ApiErr>());
    });

    test('a malformed category makes the whole answer unexpected', () async {
      sure.categories.add({'id': '', 'name': 'x'});
      final result = await sure
          .client(logger: log)
          .fetchCategories(address, testKey);
      expect(failureOf(result).kind, ApiFailureKind.unexpected);
    });
  });

  test('ApiTransaction.fromJson rejects what Sure does not send', () {
    expect(
      ApiTransaction.fromJson(jsonDecode('{"id":"x"}'), alreadyExisted: false),
      isNull,
    );
    expect(ApiTransaction.fromJson([], alreadyExisted: false), isNull);
  });
}

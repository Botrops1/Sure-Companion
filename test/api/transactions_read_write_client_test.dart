import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/api_result.dart';
import 'package:sure_companion/api/api_transaction.dart';
import 'package:sure_companion/domain/server_address.dart';
import 'package:sure_companion/security/safe_logger.dart';

import '../support/fake_sure.dart';
import '../support/log_text.dart';

ServerAddress get address => ServerAddress.parse(
  'https://sure.example.ts.net',
  allowUnencrypted: false,
).address!;

ApiFailure failureOf(ApiResult<Object?> result) => (result as ApiErr).failure;

/// M5: read the month, read one transaction, change it, delete it.
void main() {
  late FakeSure sure;
  late SafeLogger log;
  setUp(() {
    sure = FakeSure()..upHosts.add('sure.example.ts.net');
    sure.setAccount('acc-1', 'Test Wallet', cents: 10000);
    sure.setAccount('acc-2', 'Test Jar', cents: 5000);
    sure.setCategory('cat-food', 'Food');
    sure.setCategory('cat-fun', 'Fun');
    log = SafeLogger();
  });

  group('fetchTransactions', () {
    test('asks for the accounts and the period, 100 per page', () async {
      sure.addWebTransaction(
        accountId: 'acc-1',
        date: '2026-11-05',
        cents: 1250,
      );
      sure.addWebTransaction(
        accountId: 'acc-2',
        date: '2026-11-06',
        cents: 300,
      );
      sure.addWebTransaction(
        accountId: 'acc-1',
        date: '2026-10-31',
        cents: 900,
      );
      final result = await sure
          .client(logger: log)
          .fetchTransactions(
            address,
            testKey,
            accountIds: ['acc-1', 'acc-2'],
            startDate: '2026-11-01',
            endDate: '2026-11-30',
          );
      final items = (result as ApiOk<TransactionsDownload>).value.items;
      // The October one is outside the period.
      expect(items.map((t) => t.date), ['2026-11-06', '2026-11-05']);

      final call = sure.listCalls.single;
      expect(call.url.queryParametersAll['account_ids[]'], ['acc-1', 'acc-2']);
      expect(call.url.queryParameters['start_date'], '2026-11-01');
      expect(call.url.queryParameters['end_date'], '2026-11-30');
      expect(call.url.queryParameters['per_page'], '100');
      expect(call.headers['X-Api-Key'], testKey);
    });

    test('reads every page', () async {
      for (var i = 0; i < 5; i++) {
        sure.addWebTransaction(
          accountId: 'acc-1',
          date: '2026-11-0${i + 1}',
          cents: 100 + i,
        );
      }
      sure.forcedListPerPage = 2;
      final result = await sure
          .client(logger: log)
          .fetchTransactions(
            address,
            testKey,
            accountIds: ['acc-1'],
            startDate: '2026-11-01',
            endDate: '2026-11-30',
          );
      expect((result as ApiOk<TransactionsDownload>).value.items, hasLength(5));
      expect(sure.listCalls, hasLength(3));
    });

    test('a page that fails makes the whole list fail, never a part', () async {
      for (var i = 0; i < 5; i++) {
        sure.addWebTransaction(
          accountId: 'acc-1',
          date: '2026-11-0${i + 1}',
          cents: 100 + i,
        );
      }
      sure.forcedListPerPage = 2;
      sure.failListPage = 2;
      final result = await sure
          .client(logger: log)
          .fetchTransactions(
            address,
            testKey,
            accountIds: ['acc-1'],
            startDate: '2026-11-01',
            endDate: '2026-11-30',
          );
      expect(failureOf(result).kind, ApiFailureKind.serverError);
    });

    test(
      'an element it cannot read is counted, not silently ignored',
      () async {
        sure.addWebTransaction(
          accountId: 'acc-1',
          date: '2026-11-05',
          cents: 1250,
        );
        sure.addUnreadableToList = true;
        final result = await sure
            .client(logger: log)
            .fetchTransactions(
              address,
              testKey,
              accountIds: ['acc-1'],
              startDate: '2026-11-01',
              endDate: '2026-11-30',
            );
        final download = (result as ApiOk<TransactionsDownload>).value;
        expect(download.items, hasLength(1));
        expect(download.unreadable, 1);
      },
    );

    test('reads the marker of splits and web transfers', () async {
      sure.addWebTransaction(
        accountId: 'acc-1',
        date: '2026-11-05',
        cents: 100,
        splitParent: true,
      );
      sure.addWebTransaction(
        accountId: 'acc-1',
        date: '2026-11-04',
        cents: 200,
        transfer: true,
      );
      sure.addWebTransaction(
        accountId: 'acc-1',
        date: '2026-11-03',
        cents: 300,
        externalId: 'abc',
        source: 'sure_companion',
      );
      final result = await sure
          .client(logger: log)
          .fetchTransactions(
            address,
            testKey,
            accountIds: ['acc-1'],
            startDate: '2026-11-01',
            endDate: '2026-11-30',
          );
      final items = (result as ApiOk<TransactionsDownload>).value.items;
      expect(items.map((t) => t.readOnlyReason), [
        'split',
        'web_transfer',
        null,
      ]);
      expect(items.last.externalId, 'abc');
      expect(items.last.source, 'sure_companion');
    });

    test('a 401 is reported as such', () async {
      final result = await sure
          .client(logger: log)
          .fetchTransactions(
            address,
            'wrong-key-0123456789abcdef0123456789abcdef',
            accountIds: ['acc-1'],
            startDate: '2026-11-01',
            endDate: '2026-11-30',
          );
      expect(failureOf(result).kind, ApiFailureKind.unauthorized);
    });
  });

  group('fetchTransaction', () {
    test('reads one transaction', () async {
      final id = sure.addWebTransaction(
        accountId: 'acc-1',
        date: '2026-11-05',
        cents: 1250,
        categoryId: 'cat-food',
        merchantId: 'shop-1',
        tagIds: ['tag-b', 'tag-a'],
      );
      final result = await sure
          .client(logger: log)
          .fetchTransaction(address, testKey, id);
      final tx = (result as ApiOk<ApiTransaction>).value;
      expect(tx.id, id);
      expect(tx.amountCents, 1250);
      expect(tx.categoryId, 'cat-food');
      expect(tx.merchantId, 'shop-1');
      expect(tx.tagIds, ['tag-b', 'tag-a']);
      expect(sure.getOneCalls.single.url.path, '/api/v1/transactions/$id');
    });

    test('a missing transaction is "not found", not "unexpected"', () async {
      final result = await sure
          .client(logger: log)
          .fetchTransaction(address, testKey, 'nope');
      expect(failureOf(result).kind, ApiFailureKind.notFound);
    });
  });

  group('updateTransaction', () {
    test(
      'sends what changed in the shape Sure expects, nothing more',
      () async {
        final id = sure.addWebTransaction(
          accountId: 'acc-1',
          date: '2026-11-05',
          cents: 1250,
          categoryId: 'cat-food',
        );
        final result = await sure
            .client(logger: log)
            .updateTransaction(
              address,
              testKey,
              id,
              const UpdateTransactionRequest(
                date: '2026-11-06',
                amountText: '20.00',
                currency: 'EUR',
                income: true,
                name: 'Gift',
                categoryId: 'cat-fun',
              ),
            );
        final tx = (result as ApiOk<ApiTransaction>).value;
        expect(tx.amountCents, 2000);
        expect(tx.income, isTrue);
        expect(tx.categoryId, 'cat-fun');

        expect(sure.patchedBodies.single, {
          'date': '2026-11-06',
          // Text, not a JSON number.
          'amount': '20.00',
          'currency': 'EUR',
          'nature': 'income',
          'name': 'Gift',
          'category_id': 'cat-fun',
          // Always sent in full (M6): without it Sure keeps the tags, and
          // with `[]` it clears them.
          'tag_ids': <String>[],
        });
        final call = sure.patchCalls.single;
        expect(call.method, 'PATCH');
        expect(call.headers['X-Api-Key'], testKey);
        // Never the account (Sure cannot change it); no merchant when there is
        // none (Sure ignores a blank one).
        expect(call.body, isNot(contains('account_id')));
        expect(call.body, isNot(contains('merchant_id')));
      },
    );

    test('sends the merchant and the full tag list (M6)', () async {
      sure
        ..setMerchant('shop-1', 'Test Shop')
        ..setMerchant('shop-2', 'Other Shop')
        ..setTag('tag-a', 'Trip')
        ..setTag('tag-b', 'Gift');
      final id = sure.addWebTransaction(
        accountId: 'acc-1',
        date: '2026-11-05',
        cents: 1250,
        categoryId: 'cat-food',
        merchantId: 'shop-1',
        tagIds: ['tag-a'],
      );
      await sure
          .client(logger: log)
          .updateTransaction(
            address,
            testKey,
            id,
            const UpdateTransactionRequest(
              date: '2026-11-05',
              amountText: '9.99',
              currency: 'EUR',
              income: false,
              name: 'Changed',
              categoryId: 'cat-food',
              merchantId: 'shop-2',
              tagIds: ['tag-b'],
            ),
          );
      final tx = sure.transactionById(id)!;
      expect(tx['merchant']['id'], 'shop-2');
      expect((tx['tags'] as List).single['id'], 'tag-b');
      expect(sure.patchedBodies.single['tag_ids'], ['tag-b']);
      expect(sure.patchedBodies.single['merchant_id'], 'shop-2');

      // An empty list clears the tags; a missing merchant is simply not sent.
      await sure
          .client(logger: log)
          .updateTransaction(
            address,
            testKey,
            id,
            const UpdateTransactionRequest(
              date: '2026-11-05',
              amountText: '9.99',
              currency: 'EUR',
              income: false,
              name: 'Changed',
            ),
          );
      expect(sure.transactionById(id)!['tags'], isEmpty);
      expect(sure.transactionById(id)!['merchant']['id'], 'shop-2');
      expect(sure.patchedBodies.last.containsKey('merchant_id'), isFalse);
    });

    test('422 and 404 are told apart', () async {
      final id = sure.addWebTransaction(
        accountId: 'acc-1',
        date: '2026-11-05',
        cents: 1250,
      );
      const body = UpdateTransactionRequest(
        date: '2026-11-05',
        amountText: '1.00',
        currency: 'EUR',
        income: false,
        name: ' ',
      );
      final rejected = await sure
          .client(logger: log)
          .updateTransaction(address, testKey, id, body);
      expect(failureOf(rejected).kind, ApiFailureKind.rejected);
      expect(failureOf(rejected).errorCode, 'validation_failed');

      final missing = await sure
          .client(logger: log)
          .updateTransaction(address, testKey, 'nope', body);
      expect(failureOf(missing).kind, ApiFailureKind.notFound);
    });
  });

  group('deleteTransaction', () {
    test('deletes by id', () async {
      final id = sure.addWebTransaction(
        accountId: 'acc-1',
        date: '2026-11-05',
        cents: 1250,
      );
      final result = await sure
          .client(logger: log)
          .deleteTransaction(address, testKey, id);
      expect(result, isA<ApiOk<bool>>());
      expect(sure.transactions, isEmpty);
      expect(sure.deleteCalls.single.method, 'DELETE');
    });

    test('an already deleted transaction is "not found"', () async {
      final result = await sure
          .client(logger: log)
          .deleteTransaction(address, testKey, 'gone');
      expect(failureOf(result).kind, ApiFailureKind.notFound);
    });
  });

  test('the log holds only templates, never ids or amounts', () async {
    final id = sure.addWebTransaction(
      accountId: 'acc-1',
      date: '2026-11-05',
      cents: 1250,
      name: 'Secret shop name',
    );
    final client = sure.client(logger: log);
    await client.fetchTransaction(address, testKey, id);
    await client.deleteTransaction(address, testKey, id);
    final text = logTextWithoutTimes(log);
    expect(text, contains('/transactions/:id'));
    expect(text, isNot(contains(id)));
    expect(text, isNot(contains('Secret')));
    expect(text, isNot(contains('1250')));
    expect(text, isNot(contains(testKey)));
  });
}

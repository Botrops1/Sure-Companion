import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/api_result.dart';
import 'package:sure_companion/api/api_transaction.dart';
import 'package:sure_companion/domain/server_address.dart';
import 'package:sure_companion/security/safe_logger.dart';

import '../support/fake_sure.dart';
import '../support/log_text.dart';

ServerAddress get address =>
    ServerAddress.parse('https://sure.example.ts.net').address!;

ApiFailure failureOf(ApiResult<Object?> result) => (result as ApiErr).failure;

/// `POST` and `GET /api/v1/transactions/:id/split` (Sure v0.7.6).
void main() {
  late FakeSure sure;
  late SafeLogger log;
  late String parent;

  setUp(() {
    sure = FakeSure()..upHosts.add('sure.example.ts.net');
    sure.setAccount('acc-1', 'Test Wallet', cents: 10000);
    sure.setCategory('cat-food', 'Food');
    sure.setCategory('cat-fun', 'Fun');
    sure.setTag('tag-1', 'Test Tag');
    log = SafeLogger();
    parent = sure.addWebTransaction(
      accountId: 'acc-1',
      date: '2026-11-05',
      cents: 5050,
      categoryId: 'cat-food',
    );
  });

  const request = SplitRequest(
    parts: [
      (amountText: '30.00', categoryId: 'cat-food'),
      (amountText: '20.50', categoryId: 'cat-fun'),
    ],
    tagIds: ['tag-1'],
  );

  test('sends the parts in Sure\'s body shape and reads the answer', () async {
    final result = await sure
        .client(logger: log)
        .createSplit(address, testKey, parent, request);
    final split = (result as ApiOk<ApiSplit>).value;
    expect(split.parts.map((p) => p.amountCents), [3000, 2050]);
    expect(split.parts.map((p) => p.categoryId), ['cat-food', 'cat-fun']);

    final sent = sure.requests.last;
    expect(sent.method, 'POST');
    expect(sent.url.path, '/api/v1/transactions/$parent/split');
    expect(sure.splitBodies.single, {
      'splits': [
        {
          'amount': '30.00',
          'category_id': 'cat-food',
          'tag_ids': ['tag-1'],
        },
        {
          'amount': '20.50',
          'category_id': 'cat-fun',
          'tag_ids': ['tag-1'],
        },
      ],
    });
  });

  test('parts that do not add up are refused with 422 (rejected)', () async {
    final result = await sure
        .client(logger: log)
        .createSplit(
          address,
          testKey,
          parent,
          const SplitRequest(
            parts: [
              (amountText: '30.00', categoryId: 'cat-food'),
              (amountText: '20.49', categoryId: 'cat-fun'),
            ],
          ),
        );
    expect(failureOf(result).kind, ApiFailureKind.rejected);
    expect(sure.transactions, hasLength(1), reason: 'nothing was split');
  });

  test('a second split of the same transaction is refused', () async {
    final client = sure.client(logger: log);
    await client.createSplit(address, testKey, parent, request);
    final again = await client.createSplit(address, testKey, parent, request);
    expect(failureOf(again).kind, ApiFailureKind.rejected);
    expect(sure.transactions, hasLength(3));
  });

  test('reading: 404 when it is not split, the parts when it is', () async {
    final client = sure.client(logger: log);
    final before = await client.fetchSplit(address, testKey, parent);
    expect(failureOf(before).kind, ApiFailureKind.notFound);

    await client.createSplit(address, testKey, parent, request);
    final after = await client.fetchSplit(address, testKey, parent);
    expect((after as ApiOk<ApiSplit>).value.parts, hasLength(2));
  });

  test('a split answer that is not a split is "unexpected", not a crash', () {
    expect(ApiSplit.fromJson(null), isNull);
    expect(ApiSplit.fromJson({'children': []}), isNull);
    expect(
      ApiSplit.fromJson({
        'children': [1],
      }),
      isNull,
    );
  });

  test('the log has the path template and the status, never an id, an amount '
      'or a category', () async {
    await sure
        .client(logger: log)
        .createSplit(address, testKey, parent, request);
    final text = logTextWithoutTimes(log);
    expect(text, contains('/transactions/:id/split'));
    expect(text, isNot(contains(parent)));
    expect(text, isNot(contains('30.00')));
    expect(text, isNot(contains('cat-food')));
    expect(text, isNot(contains('tag-1')));
  });
}

// M6: GET /tags, GET /merchants (plain arrays) and POST /merchants (a CSV upload),
// shaped like Sure v0.7.6's controllers.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sure_companion/api/api_result.dart';
import 'package:sure_companion/api/sure_api_client.dart';
import 'package:sure_companion/domain/server_address.dart';
import 'package:sure_companion/security/safe_logger.dart';

import '../support/fake_sure.dart';
import '../support/log_text.dart';

ServerAddress get address =>
    ServerAddress.parse('https://sure.example.ts.net').address!;

T okOf<T>(ApiResult<T> result) => (result as ApiOk<T>).value;
ApiFailure failureOf(ApiResult<Object?> result) => (result as ApiErr).failure;

SureApiClient answering(String body, {int status = 200, SafeLogger? log}) =>
    SureApiClient(
      httpClient: MockClient((_) async => http.Response(body, status)),
      logger: log ?? SafeLogger(),
    );

void main() {
  late FakeSure sure;
  late SafeLogger log;
  setUp(() {
    sure = FakeSure()
      ..upHosts.add('sure.example.ts.net')
      ..setTag('t1', 'Trip', color: '#3b82f6')
      ..setTag('t2', 'Gift')
      ..setMerchant('m1', 'Test Shop')
      ..setMerchant('m2', 'Provider Shop', type: 'ProviderMerchant');
    log = SafeLogger();
  });

  group('tags', () {
    test('a plain array of id, name and colour', () async {
      final tags = okOf(
        await sure.client(logger: log).fetchTags(address, testKey),
      );
      expect(tags.map((t) => t.name), ['Trip', 'Gift']);
      expect(tags.first.color, '#3b82f6');
      expect(sure.tagsCalls.single.headers['X-Api-Key'], testKey);
    });

    test('a wrong key is 401; the log holds no names', () async {
      final result = await sure.client(logger: log).fetchTags(address, 'wrong');
      expect(failureOf(result).kind, ApiFailureKind.unauthorized);
      await sure.client(logger: log).fetchTags(address, testKey);
      final text = logTextWithoutTimes(log);
      expect(text, contains('GET /tags status=200'));
      expect(text, isNot(contains('Trip')));
    });

    test('something that is not an array, or one bad tag, is unusable (a '
        'half-read list would make the others look deleted)', () async {
      final object = await answering('{"tags":[]}').fetchTags(address, testKey);
      expect(failureOf(object).kind, ApiFailureKind.unexpected);
      final bad = await answering(
        jsonEncode([
          {'id': 't1', 'name': 'Ok'},
          {'name': 'No id'},
        ]),
      ).fetchTags(address, testKey);
      expect(failureOf(bad).kind, ApiFailureKind.unexpected);
      final html = await answering('<html>').fetchTags(address, testKey);
      expect(failureOf(html).kind, ApiFailureKind.unexpected);
    });

    test('an empty family has an empty list, which is fine', () async {
      expect(okOf(await answering('[]').fetchTags(address, testKey)), isEmpty);
    });
  });

  group('merchants', () {
    test('a plain array of id, name and type', () async {
      final merchants = okOf(
        await sure.client(logger: log).fetchMerchants(address, testKey),
      );
      expect(merchants.map((m) => m.name), ['Test Shop', 'Provider Shop']);
      expect(merchants.last.type, 'ProviderMerchant');
    });

    test('a merchant that is not understood makes the list unusable', () async {
      final bad = await answering(
        '[{"id":"m1","name":"A"},{"id":7,"name":"B"}]',
      ).fetchMerchants(address, testKey);
      expect(failureOf(bad).kind, ApiFailureKind.unexpected);
    });
  });

  group('POST /tags (issue #61)', () {
    test('sends name and colour under "tag" and reads the tag back', () async {
      final tag = okOf(
        await sure
            .client(logger: log)
            .createTag(address, testKey, 'Concert', '#4da568'),
      );
      expect(tag.name, 'Concert');
      expect(tag.color, '#4da568');
      final call = sure.requests.firstWhere((r) => r.method == 'POST');
      expect(call.url.path, '/api/v1/tags');
      expect(call.headers['X-Api-Key'], testKey);
      expect(jsonDecode(call.body), {
        'tag': {'name': 'Concert', 'color': '#4da568'},
      });
    });

    test('a name the family has is refused with 422, and a wrong key with '
        '401', () async {
      final refused = await sure
          .client(logger: log)
          .createTag(address, testKey, 'Gift', '#4da568');
      expect((refused as ApiErr).failure.kind, ApiFailureKind.rejected);
      final wrong = await sure
          .client(logger: log)
          .createTag(address, 'wrong', 'Other', '#4da568');
      expect((wrong as ApiErr).failure.kind, ApiFailureKind.unauthorized);
    });
  });

  group('POST /merchants (a CSV upload, decision Q7)', () {
    test('sends a multipart body with one file part named "file" that holds a '
        'CSV with a name column and one row', () async {
      final answer = okOf(
        await sure
            .client(logger: log)
            .createMerchant(address, testKey, 'Corner Kiosk'),
      );
      expect(answer.merchants.single.name, 'Corner Kiosk');

      final call = sure.requests.firstWhere((r) => r.method == 'POST');
      expect(call.url.path, '/api/v1/merchants');
      expect(call.headers['X-Api-Key'], testKey);
      final type = call.headers['Content-Type']!;
      expect(type, startsWith('multipart/form-data; boundary='));
      final boundary = type.split('boundary=').last;
      final body = utf8.decode(call.bodyBytes);
      expect(body, startsWith('--$boundary\r\n'));
      expect(body, endsWith('--$boundary--\r\n'));
      expect(
        body,
        contains(
          'Content-Disposition: form-data; name="file"; '
          'filename="merchants.csv"\r\n',
        ),
      );
      // Sure only accepts these types for the file.
      expect(body, contains('Content-Type: text/csv\r\n'));
      expect(body, contains('\r\n\r\nname\r\n"Corner Kiosk"\r\n\r\n--'));
    });

    test('quotes in a name are doubled, so the CSV stays one cell; umlauts '
        'survive', () async {
      await sure
          .client(logger: log)
          .createMerchant(address, testKey, 'Bäckerei "Zum Eck"');
      expect(sure.merchantCreates.single, 'Bäckerei "Zum Eck"');
    });

    test(
      'a name that exists is skipped: the answer lists no merchant',
      () async {
        final answer = okOf(
          await sure
              .client(logger: log)
              .createMerchant(address, testKey, 'Test Shop'),
        );
        expect(answer.merchants, isEmpty);
        expect(
          sure.merchants.where((m) => m['name'] == 'Test Shop'),
          hasLength(1),
        );
      },
    );

    test('401, 403 and 422 are told apart', () async {
      final unauthorized = await sure
          .client(logger: log)
          .createMerchant(address, 'wrong', 'X');
      expect(failureOf(unauthorized).kind, ApiFailureKind.unauthorized);
      sure.readOnlyKeys.add(testKey);
      final readOnly = await sure
          .client(logger: log)
          .createMerchant(address, testKey, 'X');
      expect(failureOf(readOnly).kind, ApiFailureKind.forbidden);
      expect(failureOf(readOnly).errorCode, 'insufficient_scope');
      sure.readOnlyKeys.clear();
      sure.merchantCreateStatus = 422;
      final rejected = await sure
          .client(logger: log)
          .createMerchant(address, testKey, 'X');
      expect(failureOf(rejected).kind, ApiFailureKind.rejected);
    });

    test(
      'the log shows the method and the path template, never the name',
      () async {
        await sure
            .client(logger: log)
            .createMerchant(address, testKey, 'Corner Kiosk');
        final text = logTextWithoutTimes(log);
        expect(text, contains('POST /merchants status=201'));
        expect(text, isNot(contains('Kiosk')));
      },
    );

    test('an answer that is not Sure\'s is unusable', () async {
      final result = await answering(
        '{"imported":1}',
        status: 201,
      ).createMerchant(address, testKey, 'X');
      expect(failureOf(result).kind, ApiFailureKind.unexpected);
    });
  });
}

// The login calls of SureApiClient (issue #15) and how the key goes into the
// request headers. Fake HTTP only.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sure_companion/api/api_credential.dart';
import 'package:sure_companion/api/api_login.dart';
import 'package:sure_companion/api/api_result.dart';
import 'package:sure_companion/api/sure_api_client.dart';
import 'package:sure_companion/domain/server_address.dart';
import 'package:sure_companion/security/safe_logger.dart';

const device = DeviceInfo(deviceId: 'device-1', appVersion: '0.9.0');

ServerAddress address() => ServerAddress.parse(
  'https://sure.example.ts.net',
  allowUnencrypted: false,
).address!;

void main() {
  late List<http.Request> seen;
  late SafeLogger log;

  SureApiClient clientAnswering(http.Response Function(http.Request) answer) {
    seen = [];
    return SureApiClient(
      httpClient: MockClient((request) async {
        seen.add(request);
        return answer(request);
      }),
      logger: log,
    );
  }

  setUp(() => log = SafeLogger());

  http.Response json(Object body, int status) => http.Response(
    jsonEncode(body),
    status,
    headers: {'content-type': 'application/json'},
  );

  group('login', () {
    test('posts email, password and device; reads the token pair', () async {
      final client = clientAnswering(
        (_) => json({
          'access_token': 'at',
          'refresh_token': 'rt',
          'token_type': 'Bearer',
          'expires_in': 2592000,
          'user': {'id': 'u', 'email': 'tester@example.test'},
        }, 200),
      );
      final result = await client.login(
        address(),
        email: 'tester@example.test',
        password: 'pw',
        device: device,
      );

      final ok = result as ApiOk<LoginTokens>;
      expect(ok.value.accessToken, 'at');
      expect(ok.value.refreshToken, 'rt');
      final request = seen.single;
      expect(request.method, 'POST');
      expect(request.url.path, '/api/v1/auth/login');
      expect(request.headers.containsKey('X-Api-Key'), isFalse);
      expect(request.headers.containsKey('Authorization'), isFalse);
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      expect(body['email'], 'tester@example.test');
      expect(body['password'], 'pw');
      expect(body.containsKey('otp_code'), isFalse);
      expect(body['device'], {
        'device_id': 'device-1',
        'device_name': 'Sure Companion',
        'device_type': 'android',
        'os_version': 'Android',
        'app_version': '0.9.0',
      });
    });

    test('sends the code when there is one', () async {
      final client = clientAnswering(
        (_) => json({'access_token': 'at', 'refresh_token': 'rt'}, 200),
      );
      await client.login(
        address(),
        email: 'a@example.test',
        password: 'pw',
        otpCode: '123456',
        device: device,
      );
      expect(jsonDecode(seen.single.body)['otp_code'], '123456');
    });

    test('401 with mfa_required is told apart from a wrong password', () async {
      final mfa = clientAnswering(
        (_) =>
            json({'error': 'Two-factor required', 'mfa_required': true}, 401),
      );
      final first = await mfa.login(
        address(),
        email: 'a@example.test',
        password: 'pw',
        device: device,
      );
      final mfaFailure = (first as ApiErr<LoginTokens>).failure;
      expect(mfaFailure.kind, ApiFailureKind.unauthorized);
      expect(mfaFailure.mfaRequired, isTrue);

      final wrong = clientAnswering(
        (_) => json({'error': 'Invalid email or password'}, 401),
      );
      final second = await wrong.login(
        address(),
        email: 'a@example.test',
        password: 'bad',
        device: device,
      );
      expect((second as ApiErr<LoginTokens>).failure.mfaRequired, isFalse);
    });

    test('403 (login switched off) and an answer without a token', () async {
      final off = clientAnswering((_) => json({'error': 'x'}, 403));
      final forbidden = await off.login(
        address(),
        email: 'a@example.test',
        password: 'pw',
        device: device,
      );
      expect(
        (forbidden as ApiErr<LoginTokens>).failure.kind,
        ApiFailureKind.forbidden,
      );

      final odd = clientAnswering((_) => json({'hello': 'world'}, 200));
      final unexpected = await odd.login(
        address(),
        email: 'a@example.test',
        password: 'pw',
        device: device,
      );
      expect(
        (unexpected as ApiErr<LoginTokens>).failure.kind,
        ApiFailureKind.unexpected,
      );
    });

    test('a redirect is not followed', () async {
      final client = clientAnswering(
        (_) => http.Response('', 302, headers: {'location': 'https://x.test'}),
      );
      final result = await client.login(
        address(),
        email: 'a@example.test',
        password: 'pw',
        device: device,
      );
      expect(
        (result as ApiErr<LoginTokens>).failure.kind,
        ApiFailureKind.redirected,
      );
      expect(seen, hasLength(1));
    });

    test('the log has the method, the template and the status only', () async {
      final client = clientAnswering(
        (_) => json({'access_token': 'secret-at', 'refresh_token': 'rt'}, 200),
      );
      await client.login(
        address(),
        email: 'tester@example.test',
        password: 'my password',
        device: device,
      );
      final lines = log.entries.map((e) => e.format()).join('\n');
      expect(lines, contains('POST /auth/login status=200'));
      for (final secret in [
        'tester@example.test',
        'my password',
        'secret-at',
        'device-1',
        'sure.example',
      ]) {
        expect(lines, isNot(contains(secret)), reason: secret);
      }
    });
  });

  group('refresh', () {
    test('posts the refresh token and reads the new pair', () async {
      final client = clientAnswering(
        (_) => json({'access_token': 'at2', 'refresh_token': 'rt2'}, 200),
      );
      final result = await client.refreshLogin(
        address(),
        refreshToken: 'rt',
        device: device,
      );
      final tokens = (result as ApiOk<LoginTokens>).value;
      expect(tokens.accessToken, 'at2');
      expect(tokens.refreshToken, 'rt2');
      expect(seen.single.url.path, '/api/v1/auth/refresh');
      expect(jsonDecode(seen.single.body)['refresh_token'], 'rt');
      expect(seen.single.headers.containsKey('Authorization'), isFalse);
    });

    test(
      'an answer without a new refresh token still gives the access token',
      () async {
        final client = clientAnswering(
          (_) => json({'access_token': 'at2'}, 200),
        );
        final result = await client.refreshLogin(
          address(),
          refreshToken: 'rt',
          device: device,
        );
        expect((result as ApiOk<LoginTokens>).value.refreshToken, isNull);
      },
    );
  });

  group('which header carries the key', () {
    test('an API key goes in X-Api-Key, nowhere else', () async {
      final client = clientAnswering(
        (_) => json({'id': 'f', 'name': 'F', 'currency': 'EUR'}, 200),
      );
      await client.fetchFamilySettings(address(), 'plain-api-key');
      expect(seen.single.headers['X-Api-Key'], 'plain-api-key');
      expect(seen.single.headers.containsKey('Authorization'), isFalse);
    });

    test('a login token goes in Authorization: Bearer, nowhere else', () async {
      final client = clientAnswering(
        (_) => json({'id': 'f', 'name': 'F', 'currency': 'EUR'}, 200),
      );
      await client.fetchFamilySettings(
        address(),
        ApiCredential.forLoginToken('the-token'),
      );
      expect(seen.single.headers['Authorization'], 'Bearer the-token');
      expect(seen.single.headers.containsKey('X-Api-Key'), isFalse);
    });

    test('the health check sends neither', () async {
      final client = clientAnswering((_) => http.Response('OK', 200));
      await client.probe(address());
      expect(seen.single.headers.containsKey('Authorization'), isFalse);
      expect(seen.single.headers.containsKey('X-Api-Key'), isFalse);
    });

    test('an API key that happens to look odd is still an API key', () {
      expect(ApiCredential.isLoginToken('a' * 64), isFalse);
      expect(ApiCredential.isLoginToken('Bearer abc'), isFalse);
      expect(
        ApiCredential.isLoginToken(ApiCredential.forLoginToken('x')),
        isTrue,
      );
    });
  });
}

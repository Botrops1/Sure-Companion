// Email and password login (issue #15): the controller, with a fake Sure that
// answers /auth/login and /auth/refresh like Sure v0.7.6. Tested with fakes
// only; no real server was involved.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/api_credential.dart';
import 'package:sure_companion/state/connection_controller.dart';

import '../support/app_env.dart';
import '../support/fake_sure.dart';

void main() {
  late AppEnv env;
  late FakeSure sure;

  setUp(() {
    env = AppEnv();
    sure = env.sure;
  });
  tearDown(() => env.dispose());

  Future<ConnectionController> ready() async {
    final c = env.newConnection();
    await c.load();
    await c.addAddress('https://sure.example.ts.net');
    return c;
  }

  Future<SignInResult> signIn(
    ConnectionController c, {
    String? email,
    String? password,
    String? code,
    bool allowFamilyChange = false,
  }) => c.signIn(
    email: email ?? sure.loginEmail,
    password: password ?? sure.loginPassword,
    otpCode: code,
    allowFamilyChange: allowFamilyChange,
  );

  String? stored(String key) => env.store.values[key];

  group('signing in', () {
    test('works, and the token is used as a Bearer token', () async {
      final c = await ready();
      expect(await signIn(c), SignInResult.success);

      expect(c.phase, ConnectionPhase.connected);
      expect(c.hasKey, isTrue);
      expect(c.familyName, 'Test Family');
      expect(
        stored('api_key'),
        ApiCredential.forLoginToken(sure.lastAccessToken!),
      );
      expect(stored('login_refresh_token'), sure.lastRefreshToken);

      final check = sure.familyCalls.last;
      expect(check.headers['Authorization'], 'Bearer ${sure.lastAccessToken}');
      expect(check.headers.containsKey('X-Api-Key'), isFalse);
    });

    test('later requests (the sync) carry the same Bearer token', () async {
      final c = await ready();
      await signIn(c);
      sure.setAccount('a1', 'Test Wallet');
      final session = (await c.openSession()).session!;
      expect(ApiCredential.isLoginToken(session.apiKey), isTrue);
      final accounts = sure.accountsCalls;
      expect(accounts, isNotEmpty);
      for (final call in accounts) {
        expect(call.headers['Authorization'], startsWith('Bearer '));
        expect(call.headers.containsKey('X-Api-Key'), isFalse);
      }
    });

    test('the password and the email are never stored', () async {
      final c = await ready();
      await signIn(c);
      final everything = [
        ...env.store.values.values,
        ...(await env.settings.getAll()).values.whereType<String>(),
      ].join('\n');
      expect(everything, isNot(contains(sure.loginPassword)));
      expect(everything, isNot(contains(sure.loginEmail)));
    });

    test('nothing private reaches the log', () async {
      final c = await ready();
      await signIn(c);
      sure.expireAccessTokens();
      await c.checkConnection(force: true);
      await signIn(c, password: 'wrong password');
      final lines = env.log.entries.map((e) => e.format()).join('\n');
      expect(lines, contains('POST /auth/login'));
      for (final secret in [
        sure.loginEmail,
        sure.loginPassword,
        'wrong password',
        sure.lastAccessToken!,
        sure.lastRefreshToken!,
        'device',
      ]) {
        expect(lines, isNot(contains(secret)), reason: secret);
      }
    });

    test(
      'sends the device Sure asks for, with the same id every time',
      () async {
        final c = await ready();
        await signIn(c);
        await signIn(c);
        final first = sure.loginBodies[0]['device'] as Map<String, dynamic>;
        final second = sure.loginBodies[1]['device'] as Map<String, dynamic>;
        expect(first['device_type'], 'android');
        expect(first['device_name'], 'Sure Companion');
        expect(
          first.keys,
          containsAll(['device_id', 'os_version', 'app_version']),
        );
        expect(first['device_id'], isNotEmpty);
        expect(second['device_id'], first['device_id']);
        expect(sure.loginBodies[0].containsKey('otp_code'), isFalse);
      },
    );

    test('empty fields: refused without asking the server', () async {
      final c = await ready();
      expect(await signIn(c, email: ' '), SignInResult.invalidFormat);
      expect(await signIn(c, password: ''), SignInResult.invalidFormat);
      expect(sure.loginBodies, isEmpty);
    });

    test('a wrong password saves nothing and keeps an existing key', () async {
      final c = await ready();
      expect(await c.submitKey(testKey), KeySubmitResult.success);
      expect(await signIn(c, password: 'wrong'), SignInResult.wrongCredentials);
      expect(stored('api_key'), testKey);
      expect(c.phase, ConnectionPhase.connected);
    });

    test('a server that does not allow it: its own answer', () async {
      sure.localLoginDisabled = true;
      final c = await ready();
      expect(await signIn(c), SignInResult.loginDisabled);
      expect(stored('api_key'), isNull);
    });

    test('server not reachable: offline, nothing saved', () async {
      sure.upHosts.clear();
      final c = await ready();
      expect(await signIn(c), SignInResult.offline);
      expect(stored('api_key'), isNull);
      expect(sure.loginBodies, isEmpty);
    });

    test('a key typed by hand can never be a login token', () async {
      final c = await ready();
      expect(
        await c.submitKey(ApiCredential.forLoginToken('anything')),
        KeySubmitResult.invalidFormat,
      );
      expect(stored('api_key'), isNull);
    });
  });

  group('two-factor code', () {
    setUp(() => sure.mfaCode = '123456');

    test('first the password, then the code', () async {
      final c = await ready();
      expect(await signIn(c), SignInResult.needsCode);
      expect(stored('api_key'), isNull, reason: 'nothing saved yet');

      expect(await signIn(c, code: ' 123456 '), SignInResult.success);
      expect(sure.loginBodies.last['otp_code'], '123456');
      expect(stored('api_key'), isNotNull);
      expect(c.phase, ConnectionPhase.connected);
    });

    test('a wrong code is its own answer and saves nothing', () async {
      final c = await ready();
      await signIn(c);
      expect(await signIn(c, code: '000000'), SignInResult.wrongCode);
      expect(stored('api_key'), isNull);
      // Try again with the right one.
      expect(await signIn(c, code: '123456'), SignInResult.success);
    });

    test('a wrong password is not mistaken for a missing code', () async {
      final c = await ready();
      expect(await signIn(c, password: 'wrong'), SignInResult.wrongCredentials);
    });
  });

  group('a different family', () {
    test(
      'asks first; yes keeps the login without asking for the code again',
      () async {
        sure.mfaCode = '123456';
        final c = await ready();
        expect(await c.submitKey(testKey), KeySubmitResult.success);
        sure.family = 'ffffffff-0000-0000-0000-000000000001';
        await signIn(c);
        expect(
          await signIn(c, code: '123456'),
          SignInResult.needsFamilyConfirmation,
        );
        expect(stored('api_key'), testKey, reason: 'not replaced yet');
        final logins = sure.loginBodies.length;

        expect(await c.confirmPendingSignIn(), SignInResult.success);
        expect(sure.loginBodies.length, logins, reason: 'no second login');
        expect(ApiCredential.isLoginToken(stored('api_key')!), isTrue);
      },
    );

    test('no: the tokens are forgotten and nothing changes', () async {
      final c = await ready();
      expect(await c.submitKey(testKey), KeySubmitResult.success);
      sure.family = 'ffffffff-0000-0000-0000-000000000001';
      expect(await signIn(c), SignInResult.needsFamilyConfirmation);
      c.discardPendingSignIn();
      expect(stored('api_key'), testKey);
      expect(await c.confirmPendingSignIn(), SignInResult.serverProblem);
      expect(stored('api_key'), testKey);
    });
  });

  group('key and login replace each other', () {
    test('an API key after a login removes the old refresh token', () async {
      final c = await ready();
      await signIn(c);
      expect(stored('login_refresh_token'), isNotNull);
      expect(await c.submitKey(testKey), KeySubmitResult.success);
      expect(stored('api_key'), testKey);
      expect(stored('login_refresh_token'), isNull);
    });

    test('removing the key removes the tokens too', () async {
      final c = await ready();
      await signIn(c);
      await c.removeKey();
      expect(stored('api_key'), isNull);
      expect(stored('login_refresh_token'), isNull);
      expect(c.phase, ConnectionPhase.noKey);
    });

    test('the device id is kept when the key is removed', () async {
      final c = await ready();
      await signIn(c);
      final id = stored('device_id');
      expect(id, isNotNull);
      await c.removeKey();
      expect(stored('device_id'), id);
    });
  });

  group('the token expires after 30 days', () {
    test('a refresh gives a new pair, stored before it is used', () async {
      final c = await ready();
      await signIn(c);
      final oldAccess = sure.lastAccessToken!;
      final oldRefresh = sure.lastRefreshToken!;
      sure.expireAccessTokens();

      await c.checkConnection(force: true);

      expect(c.phase, ConnectionPhase.connected);
      expect(sure.refreshBodies, hasLength(1));
      expect(sure.refreshBodies.single['refresh_token'], oldRefresh);
      expect(sure.lastAccessToken, isNot(oldAccess));
      expect(
        stored('api_key'),
        ApiCredential.forLoginToken(sure.lastAccessToken!),
      );
      expect(stored('login_refresh_token'), sure.lastRefreshToken);
    });

    test(
      'the next check uses the new token without refreshing again',
      () async {
        final c = await ready();
        await signIn(c);
        sure.expireAccessTokens();
        await c.checkConnection(force: true);
        await c.checkConnection(force: true);
        expect(c.phase, ConnectionPhase.connected);
        expect(sure.refreshBodies, hasLength(1));
      },
    );

    test(
      'a refresh token the server refuses: "key rejected", nothing deleted',
      () async {
        final c = await ready();
        await signIn(c);
        final access = stored('api_key');
        final refresh = stored('login_refresh_token');
        sure.expireAccessTokens();
        sure.validRefreshTokens.clear();

        await c.checkConnection(force: true);

        expect(c.phase, ConnectionPhase.keyRejected);
        expect(stored('api_key'), access);
        expect(stored('login_refresh_token'), refresh);
        expect(c.hasKey, isTrue);
      },
    );

    test('a network failure while refreshing is not "key rejected"', () async {
      final c = await ready();
      await signIn(c);
      sure.expireAccessTokens();
      sure.failRefreshCalls = 1;

      await c.checkConnection(force: true);
      expect(c.phase, ConnectionPhase.offline);
      expect(stored('login_refresh_token'), isNotNull);

      await c.checkConnection(force: true);
      expect(c.phase, ConnectionPhase.connected, reason: 'recovers by itself');
    });

    test('an API key that stops working never tries to refresh', () async {
      final c = await ready();
      await c.submitKey(testKey);
      sure.validKeys.clear();
      await c.checkConnection(force: true);
      expect(c.phase, ConnectionPhase.keyRejected);
      expect(sure.refreshBodies, isEmpty);
    });

    test(
      'a login without a stored refresh token ends as "key rejected"',
      () async {
        final c = await ready();
        await signIn(c);
        env.store.values.remove('login_refresh_token');
        sure.expireAccessTokens();
        await c.checkConnection(force: true);
        expect(c.phase, ConnectionPhase.keyRejected);
        expect(sure.refreshBodies, isEmpty);
      },
    );

    test('a restart refreshes the same way', () async {
      final c = await ready();
      await signIn(c);
      sure.expireAccessTokens();

      final restarted = env.newConnection();
      await restarted.load();
      expect(restarted.phase, ConnectionPhase.connected);
      expect(sure.refreshBodies, hasLength(1));
    });
  });
}

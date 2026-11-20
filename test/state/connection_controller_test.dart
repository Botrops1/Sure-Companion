import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/sure_api_client.dart';
import 'package:sure_companion/domain/server_address.dart';
import 'package:sure_companion/security/safe_logger.dart';
import 'package:sure_companion/state/connection_controller.dart';

import '../support/app_env.dart';
import '../support/fake_sure.dart';
import '../support/memory_secret_store.dart';

void main() {
  late AppEnv env;
  late FakeSure sure;
  late MemorySecretStore store;
  late SafeLogger log;
  late DateTime now;

  ConnectionController newController() => env.newConnection();

  setUp(() {
    now = DateTime(2026, 11, 12, 10);
    env = AppEnv(clock: () => now);
    sure = env.sure;
    store = env.store;
    log = env.log;
  });
  tearDown(() => env.dispose());

  Future<ConnectionController> connected() async {
    final c = newController();
    await c.load();
    await c.addAddress('https://sure.example.ts.net');
    expect(await c.submitKey(testKey), KeySubmitResult.success);
    return c;
  }

  group('first start', () {
    test('no key: phase noKey, nothing is contacted', () async {
      final c = newController();
      await c.load();
      expect(c.phase, ConnectionPhase.noKey);
      expect(c.hasKey, isFalse);
      expect(sure.requests, isEmpty);
    });

    test('a broken secure storage is shown, and nothing is deleted', () async {
      store.values['api_key'] = testKey;
      store.failing = true;
      final c = newController();
      await c.load();
      expect(c.phase, ConnectionPhase.storageError);
      store.failing = false;
      expect(store.values['api_key'], testKey);
      await c.load();
      // Storage works again: the key is still there (no address stored, so offline).
      expect(c.phase, ConnectionPhase.offline);
      expect(c.hasKey, isTrue);
    });
  });

  group('addresses (M1 steps 1 and 6)', () {
    test('adds, normalises, persists and keeps the order', () async {
      final c = newController();
      await c.load();
      expect(await c.addAddress('SURE.example.ts.net/'), isNull);
      expect(await c.addAddress('192.168.1.20'), isNull);
      expect(c.settings.addresses, [
        'https://sure.example.ts.net',
        'https://192.168.1.20',
      ]);
      await c.moveAddress(1, -1);
      expect(c.settings.addresses.first, 'https://192.168.1.20');

      final again = newController();
      await again.load();
      expect(again.settings.addresses, c.settings.addresses);
    });

    test('http is refused, on the home network too (plan 9.2)', () async {
      final c = newController();
      await c.load();
      for (final text in [
        'http://finance.example.org',
        'http://192.168.1.20:3000',
      ]) {
        expect(await c.addAddress(text), AddressRejection.httpNotSupported);
      }
      expect(c.settings.addresses, isEmpty);
    });

    test('at most three, no duplicates', () async {
      final c = newController();
      await c.load();
      expect(await c.addAddress('https://a.example.org'), isNull);
      expect(
        await c.addAddress('https://A.example.org/'),
        AddressRejection.duplicate,
      );
      expect(await c.addAddress('https://b.example.org'), isNull);
      expect(await c.addAddress('https://c.example.org'), isNull);
      expect(
        await c.addAddress('https://d.example.org'),
        AddressRejection.tooMany,
      );
      expect(c.settings.addresses, hasLength(3));
    });

    test('test button: reachable or not', () async {
      final c = newController();
      await c.load();
      await c.addAddress('https://sure.example.ts.net');
      await c.addAddress('https://down.example.org');
      expect((await c.testAddress(0)).isReachable, isTrue);
      expect((await c.testAddress(1)).isReachable, isFalse);
    });

    test('an old http address is listed but never contacted', () async {
      await env.settings.set(
        'server_addresses',
        '["http://192.168.1.20:3000"]',
      );
      sure.upHosts.add('192.168.1.20');
      final c = newController();
      await c.load();
      expect(c.settings.addresses, ['http://192.168.1.20:3000']);
      expect(c.settings.checks.single.isOk, isFalse);
      expect((await c.testAddress(0)).isReachable, isFalse);
      expect(sure.requests, isEmpty);
    });

    test('updating with only an http address says it needs https', () async {
      await env.settings.set(
        'server_addresses',
        '["http://192.168.1.20:3000"]',
      );
      store.values['api_key'] = testKey;
      sure.upHosts.add('192.168.1.20');
      final c = newController();
      await c.load();
      expect(c.phase, ConnectionPhase.insecureAddress);
      expect(sure.requests, isEmpty);
      expect(store.values['api_key'], testKey, reason: 'nothing is deleted');

      await c.addAddress('https://sure.example.ts.net');
      await c.checkConnection(force: true);
      expect(c.phase, ConnectionPhase.connected);
    });
  });

  group('trusting the server certificate (plan 9.2)', () {
    setUp(() {
      sure.upHosts.add('192.168.1.20');
      sure.ownCertificates['192.168.1.20'] = homeCertificate;
    });

    test(
      'test shows the fingerprint; trusting it makes it reachable',
      () async {
        final c = newController();
        await c.load();
        await c.addAddress('https://192.168.1.20');
        final first = await c.testAddress(0);
        expect(first.outcome, ProbeOutcome.untrustedCertificate);
        expect(first.fingerprint, homeCertificate);

        await c.trustCertificate(0, first.fingerprint!);
        expect(c.settings.pins, {'https://192.168.1.20': homeCertificate});
        expect((await c.testAddress(0)).isReachable, isTrue);
        expect(
          log.entries.map((e) => e.event),
          contains(LogEvent.certificateTrusted),
        );

        // Survives a restart.
        final again = newController();
        await again.load();
        expect(again.settings.checks.single.address!.pin, homeCertificate);
      },
    );

    test('the key is refused before trusting, and works after', () async {
      final c = newController();
      await c.load();
      await c.addAddress('https://192.168.1.20');
      expect(await c.submitKey(testKey), KeySubmitResult.certificateProblem);
      expect(store.values.containsKey('api_key'), isFalse);
      expect(sure.requests, isEmpty, reason: 'the key never left the phone');

      await c.trustCertificate(0, homeCertificate);
      expect(await c.submitKey(testKey), KeySubmitResult.success);
      expect(c.activeAddress!.address.kind, AddressKind.ownCertificate);
    });

    test('a changed certificate stops the sync and says so', () async {
      final c = newController();
      await c.load();
      await c.addAddress('https://192.168.1.20');
      await c.trustCertificate(0, homeCertificate);
      expect(await c.submitKey(testKey), KeySubmitResult.success);

      sure.ownCertificates['192.168.1.20'] = otherCertificate;
      final sent = sure.requests.length;
      await c.checkConnection(force: true);
      expect(c.phase, ConnectionPhase.certificateProblem);
      expect(c.untrustedCertificate!.changed, isTrue);
      expect(c.untrustedCertificate!.fingerprint, otherCertificate);
      expect(sure.requests.length, sent, reason: 'nothing was sent');
      expect(store.values['api_key'], testKey, reason: 'nothing is deleted');

      // The user made a new certificate and trusts it.
      await c.trustCertificate(0, otherCertificate);
      await c.checkConnection(force: true);
      expect(c.phase, ConnectionPhase.connected);
      expect(c.untrustedCertificate, isNull);
    });

    test('removing the address forgets its certificate', () async {
      final c = newController();
      await c.load();
      await c.addAddress('https://192.168.1.20');
      await c.trustCertificate(0, homeCertificate);
      await c.removeAddress(0);
      expect(c.settings.pins, isEmpty);
      await c.addAddress('https://192.168.1.20');
      expect(
        (await c.testAddress(0)).outcome,
        ProbeOutcome.untrustedCertificate,
        reason: 'adding it again asks again',
      );
    });

    test('an invalid fingerprint is never stored', () async {
      final c = newController();
      await c.load();
      await c.addAddress('https://192.168.1.20');
      await c.trustCertificate(0, 'AB:CD');
      await c.trustCertificate(5, homeCertificate);
      expect(c.settings.pins, isEmpty);
    });
  });

  group('entering the key (M1 steps 2 and 5)', () {
    test('a valid key is stored, and the family name is known', () async {
      final c = await connected();
      expect(c.phase, ConnectionPhase.connected);
      expect(c.hasKey, isTrue);
      expect(c.familyName, 'Test Family');
      expect(store.values['api_key'], testKey);
      expect(c.activeAddress!.address.kind, AddressKind.secure);
    });

    test('a wrong key is refused and NOT stored', () async {
      final c = newController();
      await c.load();
      await c.addAddress('https://sure.example.ts.net');
      expect(await c.submitKey(otherKey), KeySubmitResult.rejected);
      expect(store.values.containsKey('api_key'), isFalse);
      expect(c.phase, ConnectionPhase.noKey);
    });

    test(
      'spaces around a pasted key are ignored; odd characters refused',
      () async {
        final c = newController();
        await c.load();
        await c.addAddress('https://sure.example.ts.net');
        expect(await c.submitKey('   $testKey \n'), KeySubmitResult.success);
        expect(store.values['api_key'], testKey);
        expect(
          await c.submitKey('has space inside'),
          KeySubmitResult.invalidFormat,
        );
        expect(await c.submitKey(''), KeySubmitResult.invalidFormat);
        expect(await c.submitKey('ключ'), KeySubmitResult.invalidFormat);
      },
    );

    test('server unreachable: not stored', () async {
      sure.upHosts.clear();
      final c = newController();
      await c.load();
      await c.addAddress('https://sure.example.ts.net');
      expect(await c.submitKey(testKey), KeySubmitResult.offline);
      expect(store.values.containsKey('api_key'), isFalse);
    });

    test('other server answers are reported', () async {
      final c = newController();
      await c.load();
      await c.addAddress('https://sure.example.ts.net');
      for (final entry in {
        403: KeySubmitResult.forbidden,
        429: KeySubmitResult.rateLimited,
        500: KeySubmitResult.serverProblem,
      }.entries) {
        sure.familyStatus = entry.key;
        expect(await c.submitKey(testKey), entry.value);
      }
      expect(store.values.containsKey('api_key'), isFalse);
    });

    test(
      'replacing a key: the old one stays until the new one works',
      () async {
        final c = await connected();
        sure.validKeys.add(otherKey);
        expect(await c.submitKey('bad-key'), KeySubmitResult.rejected);
        expect(store.values['api_key'], testKey);
        expect(await c.submitKey(otherKey), KeySubmitResult.success);
        expect(store.values['api_key'], otherKey);
      },
    );

    test('a key of another family needs confirmation', () async {
      final c = await connected();
      sure.family = 'ffffffff-0000-0000-0000-000000000000';
      sure.validKeys.add(otherKey);
      expect(
        await c.submitKey(otherKey),
        KeySubmitResult.needsFamilyConfirmation,
      );
      expect(store.values['api_key'], testKey, reason: 'nothing changed yet');
      expect(
        await c.submitKey(otherKey, allowFamilyChange: true),
        KeySubmitResult.success,
      );
      expect(store.values['api_key'], otherKey);
      expect(c.settings.familyId, 'ffffffff-0000-0000-0000-000000000000');
    });

    test('remove key keeps addresses and family id', () async {
      final c = await connected();
      await c.removeKey();
      expect(c.phase, ConnectionPhase.noKey);
      expect(c.hasKey, isFalse);
      expect(store.values.containsKey('api_key'), isFalse);
      expect(c.settings.addresses, ['https://sure.example.ts.net']);
      expect(c.settings.familyId, familyId);
    });
  });

  group('opening the app again (M1 steps 3 and 4)', () {
    test(
      'offline: opens with the stored key, says offline, keeps the key',
      () async {
        await connected();
        sure.upHosts.clear(); // airplane mode
        final c = newController();
        final loading = c.load();
        expect(c.phase, ConnectionPhase.loading);
        await loading;
        expect(c.hasKey, isTrue, reason: 'no new login needed');
        expect(c.phase, ConnectionPhase.offline);
        expect(c.familyName, 'Test Family', reason: 'still shown offline');
        expect(store.values['api_key'], testKey);
      },
    );

    test('online again: connected', () async {
      await connected();
      sure.upHosts.clear();
      final c = newController();
      await c.load();
      sure.upHosts.add('sure.example.ts.net');
      await c.checkConnection(force: true);
      expect(c.phase, ConnectionPhase.connected);
    });

    test('revoked key: keyRejected, the key is NOT deleted', () async {
      await connected();
      sure.validKeys.clear(); // revoked in Sure
      final c = newController();
      await c.load();
      expect(c.phase, ConnectionPhase.keyRejected);
      expect(c.hasKey, isTrue);
      expect(store.values['api_key'], testKey);
      expect(log.entries.map((e) => e.event), contains(LogEvent.keyRejected));

      // Step 5: a new key works again.
      sure.validKeys.add(otherKey);
      expect(await c.submitKey(otherKey), KeySubmitResult.success);
      expect(c.phase, ConnectionPhase.connected);
    });

    test('an address of another family is noticed', () async {
      await connected();
      sure.family = 'ffffffff-0000-0000-0000-000000000000';
      final c = newController();
      await c.load();
      expect(c.phase, ConnectionPhase.wrongFamily);
      expect(store.values['api_key'], testKey);
      expect(c.settings.familyId, familyId, reason: 'not overwritten');
    });

    test(
      'the working address is remembered and tried first next time',
      () async {
        sure.upHosts
          ..clear()
          ..add('second.example.org');
        final c = newController();
        await c.load();
        await c.addAddress('https://first.example.org');
        await c.addAddress('https://second.example.org');
        await c.submitKey(testKey);

        sure.requests.clear();
        sure.upHosts.add('first.example.org');
        final again = newController();
        await again.load();
        expect(sure.hostsAsked.first, 'second.example.org');
        expect(again.activeAddress!.text, 'https://second.example.org');
      },
    );

    test(
      'server problems and server limits are shown, nothing is deleted',
      () async {
        await connected();
        for (final entry in {
          403: ConnectionPhase.forbidden,
          429: ConnectionPhase.rateLimited,
          500: ConnectionPhase.serverProblem,
        }.entries) {
          sure.familyStatus = entry.key;
          final c = newController();
          await c.load();
          expect(c.phase, entry.value, reason: '${entry.key}');
          expect(store.values['api_key'], testKey);
        }
      },
    );
  });

  group('checks while the app is open', () {
    test(
      'resume checks are limited to one per 60 s; forced checks are not',
      () async {
        final c = await connected();
        await c.checkConnection(force: true);
        final before = sure.familyCalls.length;

        now = now.add(const Duration(seconds: 30));
        await c.checkConnection();
        expect(sure.familyCalls.length, before, reason: 'too soon');

        now = now.add(const Duration(seconds: 31));
        await c.checkConnection();
        expect(sure.familyCalls.length, before + 1);

        await c.checkConnection(force: true);
        expect(sure.familyCalls.length, before + 2);
      },
    );

    test('only one check runs at a time', () async {
      final c = await connected();
      sure.requests.clear();
      await Future.wait([
        c.checkConnection(force: true),
        c.checkConnection(force: true),
        c.checkConnection(force: true),
      ]);
      // One running check plus one "run again", never three at once.
      expect(sure.familyCalls.length, lessThanOrEqualTo(2));
      expect(c.isChecking, isFalse);
    });

    test('without a key nothing is checked', () async {
      final c = newController();
      await c.load();
      await c.checkConnection(force: true);
      expect(sure.requests, isEmpty);
    });
  });

  group('privacy', () {
    test('nothing private reaches the log', () async {
      await connected();
      sure.validKeys.clear();
      final c = newController();
      await c.load();
      final all = log.entries.map((e) => e.format()).join('\n');
      for (final secret in [
        testKey,
        'sure.example.ts.net',
        'Test Family',
        familyId,
      ]) {
        expect(all, isNot(contains(secret)), reason: secret);
      }
    });
  });
}

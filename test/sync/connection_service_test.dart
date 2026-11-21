import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/sure_api_client.dart';
import 'package:sure_companion/data/repo/connection_repository.dart';
import 'package:sure_companion/sync/connection_service.dart';

import '../support/fake_sure.dart';

void main() {
  late FakeSure sure;
  late ConnectionService service;
  setUp(() {
    sure = FakeSure();
    service = ConnectionService(sure.client());
  });

  const settings = ConnectionSettings(
    addresses: [
      'https://one.example.ts.net',
      'https://192.168.1.20:3000',
      'https://three.example.org',
    ],
  );

  test('takes the first address that answers, in the user order', () async {
    sure.upHosts.addAll(['192.168.1.20', 'three.example.org']);
    final choice = (await service.chooseAddress(settings)).choice;
    expect(choice!.text, 'https://192.168.1.20:3000');
    expect(sure.hostsAsked, ['one.example.ts.net', '192.168.1.20']);
  });

  test('tries the last working address first', () async {
    sure.upHosts.addAll(['one.example.ts.net', 'three.example.org']);
    final s = settings.copyWith(
      lastWorkingAddress: () => 'https://three.example.org',
    );
    final choice = (await service.chooseAddress(s)).choice;
    expect(choice!.text, 'https://three.example.org');
    expect(sure.hostsAsked, ['three.example.org']);
  });

  test('falls back to the others when the last one is gone', () async {
    sure.upHosts.add('one.example.ts.net');
    final s = settings.copyWith(
      lastWorkingAddress: () => 'https://three.example.org',
    );
    final choice = (await service.chooseAddress(s)).choice;
    expect(choice!.text, 'https://one.example.ts.net');
    expect(sure.hostsAsked, ['three.example.org', 'one.example.ts.net']);
  });

  test('no address answers: null, and no key was ever sent', () async {
    final search = await service.chooseAddress(settings);
    expect(search.choice, isNull);
    expect(search.untrusted, isNull);
    final report = await service.verifyKey(settings, testKey);
    expect(report.outcome, ConnectionOutcome.offline);
    expect(sure.familyCalls, isEmpty);
  });

  test('an old http address is never contacted', () async {
    sure.upHosts.addAll(['192.168.1.20']);
    const old = ConnectionSettings(addresses: ['http://192.168.1.20:3000']);
    final search = await service.chooseAddress(old);
    expect(search.choice, isNull);
    expect(search.onlyInsecure, isTrue);
    final report = await service.verifyKey(old, testKey);
    expect(report.outcome, ConnectionOutcome.insecureAddress);
    expect(sure.requests, isEmpty);
  });

  test('an old http address next to an https one is just skipped', () async {
    sure.upHosts.add('three.example.org');
    const mixed = ConnectionSettings(
      addresses: ['http://192.168.1.20:3000', 'https://three.example.org'],
    );
    final report = await service.verifyKey(mixed, testKey);
    expect(report.outcome, ConnectionOutcome.connected);
    expect(sure.hostsAsked, isNot(contains('192.168.1.20')));
  });

  group('server certificates (plan 9.2)', () {
    const home = ConnectionSettings(addresses: ['https://192.168.1.20']);
    ConnectionSettings trusting(String pin) =>
        home.copyWith(pins: {'https://192.168.1.20': pin});

    setUp(() {
      sure.upHosts.add('192.168.1.20');
      sure.ownCertificates['192.168.1.20'] = homeCertificate;
    });

    test(
      'a new certificate: refused with its fingerprint, no key sent',
      () async {
        final report = await service.verifyKey(home, testKey);
        expect(report.outcome, ConnectionOutcome.certificateProblem);
        expect(report.untrusted!.fingerprint, homeCertificate);
        expect(report.untrusted!.changed, isFalse);
        expect(sure.requests, isEmpty, reason: 'nothing reached the server');
        expect(sure.refusedHosts, ['192.168.1.20']);
      },
    );

    test('the trusted certificate: connected', () async {
      final report = await service.verifyKey(
        trusting(homeCertificate),
        testKey,
      );
      expect(report.outcome, ConnectionOutcome.connected);
      expect(report.choice!.address.pin, homeCertificate);
      expect(sure.familyCalls, hasLength(1));
    });

    test('a changed certificate: refused as changed, no key sent', () async {
      sure.ownCertificates['192.168.1.20'] = otherCertificate;
      final report = await service.verifyKey(
        trusting(homeCertificate),
        testKey,
      );
      expect(report.outcome, ConnectionOutcome.certificateProblem);
      expect(report.untrusted!.fingerprint, otherCertificate);
      expect(report.untrusted!.changed, isTrue);
      expect(sure.requests, isEmpty);
    });

    test(
      'a pinned address refuses even a publicly trusted certificate',
      () async {
        sure.ownCertificates.remove('192.168.1.20');
        final report = await service.verifyKey(
          trusting(homeCertificate),
          testKey,
        );
        expect(report.outcome, ConnectionOutcome.certificateProblem);
        expect(report.untrusted!.fingerprint, publicCertificate);
        expect(sure.requests, isEmpty);
      },
    );

    test('another address that answers wins over a refused one', () async {
      sure.upHosts.add('three.example.org');
      const both = ConnectionSettings(
        addresses: ['https://192.168.1.20', 'https://three.example.org'],
      );
      final report = await service.verifyKey(both, testKey);
      expect(report.outcome, ConnectionOutcome.connected);
      expect(report.choice!.text, 'https://three.example.org');
      expect(report.untrusted, isNull);
    });

    test('sign-in with an untrusted certificate sends no password', () async {
      final report = await service.signIn(
        home,
        email: sure.loginEmail,
        password: sure.loginPassword,
        deviceId: 'device-1',
      );
      expect(report.outcome, SignInOutcome.certificateProblem);
      expect(sure.loginBodies, isEmpty);
      expect(sure.requests, isEmpty);
    });

    test('probe reports the fingerprint for the trust dialog', () async {
      final address = home.checks.single.address!;
      final result = await service.probe(address);
      expect(result.outcome, ProbeOutcome.untrustedCertificate);
      expect(result.fingerprint, homeCertificate);
      expect(
        (await service.probe(address.withPin(homeCertificate))).isReachable,
        isTrue,
      );
    });
  });

  test('the key is only sent to the chosen address, once', () async {
    sure.upHosts.addAll(['one.example.ts.net', 'three.example.org']);
    final report = await service.verifyKey(settings, testKey);
    expect(report.outcome, ConnectionOutcome.connected);
    expect(report.family!.name, 'Test Family');
    expect(sure.familyCalls, hasLength(1));
    expect(sure.familyCalls.single.url.host, 'one.example.ts.net');
    final withKey = sure.requests.where(
      (r) => r.headers.containsKey('X-Api-Key'),
    );
    expect(withKey, hasLength(1));
  });

  test('maps server answers to outcomes', () async {
    sure.upHosts.add('one.example.ts.net');
    sure.validKeys.clear();
    expect(
      (await service.verifyKey(settings, testKey)).outcome,
      ConnectionOutcome.keyRejected,
    );

    for (final entry in {
      403: ConnectionOutcome.forbidden,
      429: ConnectionOutcome.rateLimited,
      500: ConnectionOutcome.serverProblem,
      302: ConnectionOutcome.serverProblem,
      404: ConnectionOutcome.serverProblem,
    }.entries) {
      sure.familyStatus = entry.key;
      final report = await service.verifyKey(settings, testKey);
      expect(report.outcome, entry.value, reason: '${entry.key}');
      expect(report.choice, isNotNull, reason: 'the address did answer');
    }
  });

  test(
    'a connection that breaks mid-run is retried once, then offline',
    () async {
      sure.upHosts.add('one.example.ts.net');
      sure.failFamilyCalls = 1;
      var report = await service.verifyKey(settings, testKey);
      expect(report.outcome, ConnectionOutcome.connected);

      sure.failFamilyCalls = 5;
      sure.requests.clear();
      report = await service.verifyKey(settings, testKey);
      expect(report.outcome, ConnectionOutcome.offline);
      expect(sure.familyCalls, hasLength(2), reason: 'one retry, not more');
    },
  );
}

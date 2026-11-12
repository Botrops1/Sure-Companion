import 'package:flutter_test/flutter_test.dart';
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
      'http://192.168.1.20:3000',
      'https://three.example.org',
    ],
    allowUnencrypted: true,
  );

  test('takes the first address that answers, in the user order', () async {
    sure.upHosts.addAll(['192.168.1.20', 'three.example.org']);
    final choice = await service.chooseAddress(settings);
    expect(choice!.text, 'http://192.168.1.20:3000');
    expect(sure.hostsAsked, ['one.example.ts.net', '192.168.1.20']);
  });

  test('tries the last working address first', () async {
    sure.upHosts.addAll(['one.example.ts.net', 'three.example.org']);
    final s = settings.copyWith(
      lastWorkingAddress: () => 'https://three.example.org',
    );
    final choice = await service.chooseAddress(s);
    expect(choice!.text, 'https://three.example.org');
    expect(sure.hostsAsked, ['three.example.org']);
  });

  test('falls back to the others when the last one is gone', () async {
    sure.upHosts.add('one.example.ts.net');
    final s = settings.copyWith(
      lastWorkingAddress: () => 'https://three.example.org',
    );
    final choice = await service.chooseAddress(s);
    expect(choice!.text, 'https://one.example.ts.net');
    expect(sure.hostsAsked, ['three.example.org', 'one.example.ts.net']);
  });

  test('no address answers: null, and no key was ever sent', () async {
    expect(await service.chooseAddress(settings), isNull);
    final report = await service.verifyKey(settings, testKey);
    expect(report.outcome, ConnectionOutcome.offline);
    expect(sure.familyCalls, isEmpty);
  });

  test('an http address is never contacted while the opt-in is off', () async {
    sure.upHosts.addAll(['192.168.1.20']);
    final off = settings.copyWith(allowUnencrypted: false);
    expect(await service.chooseAddress(off), isNull);
    expect(sure.hostsAsked, isNot(contains('192.168.1.20')));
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

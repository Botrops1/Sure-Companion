// M2: from "connected" to accounts in the local database, and back from it.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/state/connection_controller.dart';

import '../support/app_env.dart';
import '../support/fake_sure.dart';

void main() {
  late AppEnv env;
  late FakeSure sure;
  late DateTime now;

  setUp(() {
    now = DateTime.utc(2026, 11, 13, 9, 15);
    env = AppEnv(clock: () => now);
    sure = env.sure;
    sure
      ..setAccount('a1', 'Test Wallet', cents: 123456)
      ..setAccount('a2', 'Test Savings', cents: 5000)
      ..setAccount('a3', 'Test Depot', type: 'investment', cents: 99900);
  });
  tearDown(() => env.dispose());

  Future<ConnectionController> connectedApp() async {
    final c = env.newConnection();
    await c.load();
    await c.addAddress('https://sure.example.ts.net');
    expect(await c.submitKey(testKey), KeySubmitResult.success);
    return c;
  }

  test('entering the key downloads family settings and all accounts', () async {
    final c = await connectedApp();
    expect(c.phase, ConnectionPhase.connected);

    final family = (await env.family.load())!;
    expect(family.id, familyId);
    expect(family.currency, 'EUR');
    expect(family.locale, 'de');
    expect(family.monthStartDay, 1);

    final all = await env.accounts.loadAll();
    expect(all.map((a) => a.name), [
      'Test Depot',
      'Test Savings',
      'Test Wallet',
    ], reason: 'every account is stored; the screens filter by kind');
    expect(
      all.every((a) => !a.selected),
      isTrue,
      reason: 'nothing preselected',
    );
    expect((await env.accounts.lastUpdated())!.toUtc(), now);
  });

  test(
    'a check on a later start refreshes balances, keeping the choice',
    () async {
      var c = await connectedApp();
      await env.accounts.setSelected('a2', true);
      await env.accounts.setSelected('a1', true);

      sure.setAccount('a1', 'Test Wallet', cents: 150000);
      now = DateTime.utc(2026, 11, 13, 18, 30);
      c = env.newConnection();
      await c.load();

      final all = await env.accounts.loadAll();
      final selected = all.where((a) => a.selected).toList();
      expect(selected.map((a) => a.id), ['a2', 'a1']);
      expect(selected.last.balanceCents, 150000);
      expect((await env.accounts.lastUpdated())!.toUtc(), now);
    },
  );

  test(
    'offline: the app opens with the last known accounts and their age',
    () async {
      await connectedApp();
      await env.accounts.setSelected('a1', true);

      sure.upHosts.clear(); // airplane mode
      now = DateTime.utc(2026, 11, 14, 8);
      final c = env.newConnection();
      await c.load();
      expect(c.phase, ConnectionPhase.offline);

      final all = await env.accounts.loadAll();
      expect(all.first.balanceCents, 123456);
      expect(
        (await env.accounts.lastUpdated())!.toUtc(),
        DateTime.utc(2026, 11, 13, 9, 15),
        reason: 'the old time stays, so the user sees how old it is',
      );
    },
  );

  test(
    'exactly three requests per check: /up, family settings, accounts',
    () async {
      final c = await connectedApp();
      sure.requests.clear();
      await c.checkConnection(force: true);
      expect(sure.requests.map((r) => r.url.path), [
        '/up',
        '/api/v1/family_settings',
        '/api/v1/accounts',
      ]);
    },
  );

  test(
    'accounts the server stopped listing are kept and marked gone',
    () async {
      await connectedApp();
      await env.accounts.setSelected('a2', true);
      sure.removeAccount('a2');
      now = DateTime.utc(2026, 11, 14);
      final c = env.newConnection();
      await c.load();

      final a2 = (await env.accounts.loadAll()).firstWhere((a) => a.id == 'a2');
      expect(a2.isGone, isTrue);
      expect(a2.selected, isTrue);
      expect(a2.balanceCents, 5000);
    },
  );

  test('more than one page of accounts is downloaded completely', () async {
    for (var i = 0; i < 7; i++) {
      sure.setAccount('x$i', 'Extra $i');
    }
    sure.forcedPerPage = 3;
    await connectedApp();
    expect(await env.accounts.loadAll(), hasLength(10));
    expect(sure.accountsCalls.length, 4, reason: '10 accounts, 3 per page');
  });

  test('a failure in the middle of the download changes nothing', () async {
    final c = await connectedApp();
    expect(await env.accounts.loadAll(), hasLength(3));

    sure.removeAccount('a1'); // the list would now be shorter...
    sure.forcedPerPage = 1;
    sure.failAccountsPage = 2; // ...but page 2 of 2 fails
    await c.checkConnection(force: true);
    expect(c.phase, ConnectionPhase.serverProblem);
    expect(sure.accountsCalls.length, 3, reason: 'pages 1 and 2 were asked');
    expect(
      (await env.accounts.loadAll()).every((a) => !a.isGone),
      isTrue,
      reason: 'a failed download must not make accounts look deleted',
    );
  });

  test('401 on the account list: key problem, old accounts stay', () async {
    final c = await connectedApp();
    sure.accountsStatus = 401;
    await c.checkConnection(force: true);
    expect(c.phase, ConnectionPhase.keyRejected);
    expect(c.hasKey, isTrue);
    expect(await env.accounts.loadAll(), hasLength(3));
  });

  test('403, 429 and a dropped connection on the account list', () async {
    final c = await connectedApp();
    sure.accountsStatus = 403;
    await c.checkConnection(force: true);
    expect(c.phase, ConnectionPhase.forbidden);
    sure.accountsStatus = 429;
    await c.checkConnection(force: true);
    expect(c.phase, ConnectionPhase.rateLimited);
    sure.accountsStatus = null;
    sure.failAccountsCalls = 1;
    await c.checkConnection(force: true);
    expect(c.phase, ConnectionPhase.offline);
    expect(await env.accounts.loadAll(), hasLength(3));
    await c.checkConnection(force: true);
    expect(c.phase, ConnectionPhase.connected);
  });

  test(
    'another family at the address: no accounts or settings stored',
    () async {
      final c = await connectedApp();
      sure.family = 'ffffffff-0000-0000-0000-000000000000';
      sure.familyName = 'Someone Else';
      sure.setAccount('z', 'Stranger Wallet', cents: 1);
      sure.removeAccount('a1');
      await c.checkConnection(force: true);

      expect(c.phase, ConnectionPhase.wrongFamily);
      expect((await env.family.load())!.id, familyId);
      final names = (await env.accounts.loadAll()).map((a) => a.name);
      expect(names, isNot(contains('Stranger Wallet')));
      expect(names, contains('Test Wallet'));
      expect(
        sure.accountsCalls.length,
        1,
        reason: 'only the first, real download',
      );
    },
  );

  test('a family settings change on the server reaches the phone', () async {
    final c = await connectedApp();
    expect((await env.family.load())!.locale, 'de');
    sure.familyName = 'Renamed Family';
    await c.checkConnection(force: true);
    expect((await env.family.load())!.name, 'Renamed Family');
  });

  test('nothing private reaches the log', () async {
    await connectedApp();
    final all = env.log.entries.map((e) => e.format()).join('\n');
    expect(all, contains('httpResponse GET /accounts status=200'));
    expect(all, contains('accountsStored count=3'));
    for (final secret in [
      'Test Wallet',
      'Test Savings',
      '123456',
      '1234,56',
      'sure.example',
      testKey,
      'per_page',
    ]) {
      expect(all, isNot(contains(secret)), reason: secret);
    }
  });

  test('a key that works but an unreachable list: key is saved', () async {
    sure.failAccountsCalls = 5;
    final c = env.newConnection();
    await c.load();
    await c.addAddress('https://sure.example.ts.net');
    expect(await c.submitKey(testKey), KeySubmitResult.success);
    expect(c.hasKey, isTrue);
    expect(c.phase, ConnectionPhase.offline);
    expect(await env.accounts.loadAll(), isEmpty);
    // Pull down later: it works.
    sure.failAccountsCalls = 0;
    await c.checkConnection(force: true);
    expect(c.phase, ConnectionPhase.connected);
    expect(await env.accounts.loadAll(), hasLength(3));
  });

  test(
    'a confirmed key of another family clears the old family\'s accounts',
    () async {
      final c = await connectedApp();
      await env.accounts.setSelected('a1', true);

      sure
        ..family = 'ffffffff-0000-0000-0000-000000000000'
        ..familyName = 'Other Family'
        ..validKeys.add(otherKey)
        ..accounts.clear()
        ..setAccount('n1', 'New Wallet', cents: 700);

      // Without confirmation nothing changes.
      expect(
        await c.submitKey(otherKey),
        KeySubmitResult.needsFamilyConfirmation,
      );
      expect((await env.accounts.loadAll()).map((a) => a.id), contains('a1'));

      expect(
        await c.submitKey(otherKey, allowFamilyChange: true),
        KeySubmitResult.success,
      );
      final all = await env.accounts.loadAll();
      expect(all.map((a) => a.id), ['n1'], reason: 'old accounts are not kept');
      expect(all.single.selected, isFalse);
      expect((await env.family.load())!.id, sure.family);
      expect(c.phase, ConnectionPhase.connected);
    },
  );
}

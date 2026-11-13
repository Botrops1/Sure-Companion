// M3: categories are downloaded after the connection check, kept in the local
// database, and not downloaded again at every check (plan 6.2 step 2, 8).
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
      ..setCategory('c-food', 'Food')
      ..setCategory('c-bread', 'Bread', parentId: 'c-food', parentName: 'Food')
      ..setCategory('c-fun', 'Fun');
  });
  tearDown(() => env.dispose());

  Future<ConnectionController> connectedApp() async {
    final c = env.newConnection();
    await c.load();
    await c.addAddress('https://sure.example.ts.net');
    expect(await c.submitKey(testKey), KeySubmitResult.success);
    return c;
  }

  test('entering the key downloads the categories', () async {
    await connectedApp();
    final all = await env.categories.loadAll();
    expect(all.map((c) => c.label), ['Food', 'Food › Bread', 'Fun']);
    expect(all.every((c) => !c.isGone), isTrue);
    expect((await env.categories.lastUpdated())!.toUtc(), now);
  });

  test('a check within 24 hours does not download them again', () async {
    final c = await connectedApp();
    sure.requests.clear();
    now = now.add(const Duration(hours: 23));
    await c.checkConnection(force: true);
    expect(sure.categoriesCalls, isEmpty);
    expect(sure.accountsCalls, hasLength(1), reason: 'balances: every check');
  });

  test('after 24 hours, and on pull to refresh, they are downloaded', () async {
    final c = await connectedApp();
    sure.requests.clear();
    now = now.add(const Duration(hours: 25));
    await c.checkConnection(force: true);
    expect(sure.categoriesCalls, hasLength(1));

    now = now.add(const Duration(minutes: 5));
    await c.checkConnection(force: true, refreshLookups: true);
    expect(sure.categoriesCalls, hasLength(2));
  });

  test(
    'a family without any category is not asked again at every check',
    () async {
      sure.categories.clear();
      final c = await connectedApp();
      expect(sure.categoriesCalls, hasLength(1));
      sure.requests.clear();
      await c.checkConnection(force: true);
      expect(sure.categoriesCalls, isEmpty);
    },
  );

  test('a category the server drops is kept, flagged as gone', () async {
    final c = await connectedApp();
    sure.removeCategory('c-fun');
    now = now.add(const Duration(hours: 30));
    await c.checkConnection(force: true);
    final all = await env.categories.loadAll();
    final fun = all.firstWhere((c) => c.id == 'c-fun');
    expect(fun.isGone, isTrue);
    expect(all.where((c) => !c.isGone), hasLength(2));
  });

  test('a renamed category shows the new name under the same id', () async {
    final c = await connectedApp();
    sure.setCategory('c-fun', 'Leisure');
    now = now.add(const Duration(hours: 30));
    await c.checkConnection(force: true);
    final fun = (await env.categories.loadAll()).firstWhere(
      (c) => c.id == 'c-fun',
    );
    expect(fun.name, 'Leisure');
    expect(fun.isGone, isFalse);
  });

  test(
    'a failing categories request keeps the old list and says why',
    () async {
      final c = await connectedApp();
      sure.categoriesStatus = 500;
      now = now.add(const Duration(hours: 30));
      await c.checkConnection(force: true);
      expect(c.phase, ConnectionPhase.serverProblem);
      expect(await env.categories.loadAll(), hasLength(3));
      expect(
        (await env.categories.lastUpdated())!.toUtc(),
        DateTime.utc(2026, 11, 13, 9, 15),
        reason: 'the old time stays',
      );
    },
  );

  test(
    'a key of another family forgets the old family\'s categories',
    () async {
      final c = await connectedApp();
      sure.family = '99999999-2222-3333-4444-555555555555';
      sure.categories.clear();
      sure.setCategory('other', 'Other family category');
      expect(
        await c.submitKey(testKey),
        KeySubmitResult.needsFamilyConfirmation,
      );
      expect(await env.categories.loadAll(), hasLength(3), reason: 'not yet');
      expect(
        await c.submitKey(testKey, allowFamilyChange: true),
        KeySubmitResult.success,
      );
      final all = await env.categories.loadAll();
      expect(all.map((c) => c.id), ['other']);
    },
  );
}

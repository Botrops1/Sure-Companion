import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/api_account.dart';
import 'package:sure_companion/api/family_settings.dart';
import 'package:sure_companion/data/db/database_holder.dart';
import 'package:sure_companion/data/repo/accounts_repository.dart';
import 'package:sure_companion/data/repo/family_settings_repository.dart';
import 'package:sure_companion/data/repo/settings_repository.dart';
import 'package:sure_companion/domain/account.dart';

import '../support/test_database.dart';

ApiAccount api(
  String id,
  String name, {
  String type = 'depository',
  int cents = 1250,
  String currency = 'EUR',
}) => ApiAccount(
  id: id,
  name: name,
  accountType: type,
  currency: currency,
  status: 'active',
  balanceCents: cents,
  cashBalanceCents: cents,
  classification: 'asset',
);

final t1 = DateTime.utc(2026, 11, 13, 10, 0);
final t2 = DateTime.utc(2026, 11, 13, 11, 30);

void main() {
  late DatabaseHolder holder;
  setUp(() => holder = memoryHolder());
  tearDown(() => holder.close());

  group('SettingsRepository', () {
    test('set, get, overwrite, delete', () async {
      final repo = SettingsRepository(holder);
      expect(await repo.get('a'), isNull);
      await repo.set('a', '1');
      expect(await repo.get('a'), '1');
      await repo.set('a', '2');
      expect(await repo.get('a'), '2');
      await repo.set('a', null);
      expect(await repo.get('a'), isNull);
    });

    test('setAll writes several keys together; null deletes', () async {
      final repo = SettingsRepository(holder);
      await repo.setAll({'a': '1', 'b': '2', 'c': '3'});
      await repo.setAll({'a': null, 'b': 'x'});
      expect(await repo.getAll(), {'b': 'x', 'c': '3'});
    });
  });

  group('FamilySettingsRepository', () {
    const eur = FamilySettings(
      id: 'f1',
      name: 'Test Family',
      currency: 'EUR',
      locale: 'de',
      dateFormat: '%d.%m.%Y',
      timezone: 'Europe/Berlin',
      monthStartDay: 25,
    );

    test('is empty before the first download', () async {
      expect(await FamilySettingsRepository(holder).load(), isNull);
    });

    test('saves and loads every field; keeps one row only', () async {
      final repo = FamilySettingsRepository(holder);
      var notified = 0;
      repo.addListener(() => notified++);
      await repo.save(eur, t1);
      final loaded = (await repo.load())!;
      expect(loaded.id, 'f1');
      expect(loaded.name, 'Test Family');
      expect(loaded.currency, 'EUR');
      expect(loaded.locale, 'de');
      expect(loaded.dateFormat, '%d.%m.%Y');
      expect(loaded.timezone, 'Europe/Berlin');
      expect(loaded.monthStartDay, 25);

      await repo.save(
        const FamilySettings(id: 'f1', name: 'Renamed', currency: 'USD'),
        t2,
      );
      final again = (await repo.load())!;
      expect(again.name, 'Renamed');
      expect(again.currency, 'USD');
      final db = await holder.get();
      expect(await db.select(db.familySettingsTable).get(), hasLength(1));
      expect(notified, 2);
    });
  });

  group('AccountsRepository', () {
    late AccountsRepository repo;
    setUp(() => repo = AccountsRepository(holder));

    Future<List<String>> names() async => [
      for (final a in await repo.loadAll()) a.name,
    ];
    Future<List<String>> selectedNames() async => [
      for (final a in await repo.loadAll())
        if (a.selected) a.name,
    ];

    test('is empty before the first download', () async {
      expect(await repo.loadAll(), isEmpty);
      expect(await repo.lastUpdated(), isNull);
    });

    test(
      'stores server accounts, not selected, with the update time',
      () async {
        await repo.replaceFromServer([
          api('a', 'Test Wallet', cents: 123456),
          api('b', 'Test Savings', type: 'depository', cents: -50),
        ], t1);
        final all = await repo.loadAll();
        expect(all.map((a) => a.name), ['Test Savings', 'Test Wallet']);
        final wallet = all.last;
        expect(wallet.balanceCents, 123456);
        expect(wallet.currency, 'EUR');
        expect(wallet.accountType, 'depository');
        expect(wallet.selected, isFalse);
        expect(wallet.isGone, isFalse);
        expect(wallet.fetchedAt.toUtc(), t1);
        expect(all.first.balanceCents, -50);
        expect((await repo.lastUpdated())!.toUtc(), t1);
      },
    );

    test('selecting appends; deselecting closes the gap', () async {
      await repo.replaceFromServer([
        api('a', 'A'),
        api('b', 'B'),
        api('c', 'C'),
      ], t1);
      await repo.setSelected('c', true);
      await repo.setSelected('a', true);
      await repo.setSelected('b', true);
      expect(await selectedNames(), ['C', 'A', 'B']);
      await repo.setSelected('a', false);
      expect(await selectedNames(), ['C', 'B']);
      final sel = (await repo.loadAll()).where((a) => a.selected).toList();
      expect(sel.map((a) => a.sortOrder), [0, 1]);
      // Selected first, the rest after.
      expect(await names(), ['C', 'B', 'A']);
    });

    test('selecting twice or an unknown id changes nothing', () async {
      await repo.replaceFromServer([api('a', 'A'), api('b', 'B')], t1);
      await repo.setSelected('a', true);
      await repo.setSelected('a', true);
      await repo.setSelected('nope', true);
      await repo.setSelected('b', false);
      expect(await selectedNames(), ['A']);
    });

    test('reorderSelected sets the order, ignoring unknown ids', () async {
      await repo.replaceFromServer([
        api('a', 'A'),
        api('b', 'B'),
        api('c', 'C'),
        api('d', 'D'),
      ], t1);
      for (final id in ['a', 'b', 'c']) {
        await repo.setSelected(id, true);
      }
      await repo.reorderSelected(['c', 'x', 'a', 'a', 'd']);
      expect(await selectedNames(), ['C', 'A', 'B'], reason: 'b follows');
      await repo.reorderSelected(['b', 'a', 'c']);
      expect(await selectedNames(), ['B', 'A', 'C']);
    });

    test(
      'a new download keeps selection and order, updates the rest',
      () async {
        await repo.replaceFromServer([api('a', 'A'), api('b', 'B')], t1);
        await repo.setSelected('b', true);
        await repo.setSelected('a', true);
        await repo.replaceFromServer([
          api('a', 'A renamed', cents: 999),
          api('b', 'B', cents: 5, currency: 'USD'),
          api('c', 'C'),
        ], t2);
        final all = await repo.loadAll();
        expect(all.map((a) => a.name), ['B', 'A renamed', 'C']);
        expect(all[0].balanceCents, 5);
        expect(all[0].currency, 'USD');
        expect(all[1].balanceCents, 999);
        expect(all[2].selected, isFalse);
        expect(all.every((a) => a.fetchedAt.toUtc() == t2), isTrue);
        expect((await repo.lastUpdated())!.toUtc(), t2);
      },
    );

    test(
      'accounts the server stops listing are marked gone, not deleted',
      () async {
        await repo.replaceFromServer([api('a', 'A'), api('b', 'B')], t1);
        await repo.setSelected('b', true);
        await repo.replaceFromServer([api('a', 'A')], t2);
        var all = await repo.loadAll();
        expect(all, hasLength(2));
        final b = all.firstWhere((a) => a.id == 'b');
        expect(b.isGone, isTrue);
        expect(b.goneOnServerAt!.toUtc(), t2);
        expect(b.selected, isTrue, reason: 'the user must decide, not the app');
        expect(b.balanceCents, 1250, reason: 'last known balance is kept');
        expect(b.fetchedAt.toUtc(), t1, reason: 'and its age stays visible');

        // Gone since t2: a later download does not move that date.
        await repo.replaceFromServer([
          api('a', 'A'),
        ], DateTime.utc(2026, 11, 14));
        all = await repo.loadAll();
        expect(all.firstWhere((a) => a.id == 'b').goneOnServerAt!.toUtc(), t2);

        // Listed again: not gone any more.
        await repo.replaceFromServer([api('a', 'A'), api('b', 'B')], t2);
        all = await repo.loadAll();
        expect(all.firstWhere((a) => a.id == 'b').isGone, isFalse);
      },
    );

    test('an empty download marks everything gone, keeps the rows', () async {
      await repo.replaceFromServer([api('a', 'A')], t1);
      await repo.replaceFromServer([], t2);
      final all = await repo.loadAll();
      expect(all.single.isGone, isTrue);
    });

    test('listeners are told after each change', () async {
      var notified = 0;
      repo.addListener(() => notified++);
      await repo.replaceFromServer([api('a', 'A')], t1);
      await repo.setSelected('a', true);
      await repo.reorderSelected(['a']);
      await repo.setShowOnHome('a', false);
      expect(notified, 4);
    });

    group('show on home (issue #42)', () {
      Future<Account> account(String id) async =>
          (await repo.loadAll()).firstWhere((a) => a.id == id);

      test('a newly added account is on the home screen', () async {
        await repo.replaceFromServer([api('a', 'A')], t1);
        expect((await account('a')).showOnHome, isTrue);
        await repo.setSelected('a', true);
        expect((await account('a')).showOnHome, isTrue);
      });

      test('the eye changes only the home flag, not the order', () async {
        await repo.replaceFromServer([api('a', 'A'), api('b', 'B')], t1);
        await repo.setSelected('a', true);
        await repo.setSelected('b', true);
        await repo.setShowOnHome('a', false);
        final all = await repo.loadAll();
        expect([for (final a in all) a.id], ['a', 'b']);
        expect(all[0].selected, isTrue);
        expect(all[0].showOnHome, isFalse);
        expect(all[1].showOnHome, isTrue);
        await repo.setShowOnHome('a', true);
        expect((await account('a')).showOnHome, isTrue);
      });

      test('an account that is not added is not changed', () async {
        await repo.replaceFromServer([api('a', 'A')], t1);
        var notified = 0;
        repo.addListener(() => notified++);
        await repo.setShowOnHome('a', false);
        await repo.setShowOnHome('nope', false);
        expect((await account('a')).showOnHome, isTrue);
        expect(notified, 0);
      });

      test(
        'removing and adding again puts it back on the home screen',
        () async {
          await repo.replaceFromServer([api('a', 'A')], t1);
          await repo.setSelected('a', true);
          await repo.setShowOnHome('a', false);
          await repo.setSelected('a', false);
          await repo.setSelected('a', true);
          expect((await account('a')).showOnHome, isTrue);
        },
      );

      test('a download keeps the choice of the eye', () async {
        await repo.replaceFromServer([api('a', 'A')], t1);
        await repo.setSelected('a', true);
        await repo.setShowOnHome('a', false);
        await repo.replaceFromServer([api('a', 'Renamed')], t2);
        final a = await account('a');
        expect(a.name, 'Renamed');
        expect(a.showOnHome, isFalse);
      });
    });
  });

  group('Account.isOfferable (decision Q17)', () {
    Account of(String type) => Account(
      id: 'x',
      name: 'x',
      accountType: type,
      currency: 'EUR',
      balanceCents: 0,
      fetchedAt: t1,
      selected: false,
      sortOrder: 0,
    );

    test('investment, crypto, loans and other liabilities are not offered', () {
      for (final type in ['investment', 'crypto', 'loan', 'other_liability']) {
        expect(of(type).isOfferable, isFalse, reason: type);
      }
    });

    test('cash-like accounts and unknown future kinds are offered', () {
      for (final type in [
        'depository',
        'credit_card',
        'other_asset',
        'property',
        'vehicle',
        'brand_new_kind',
        '',
      ]) {
        expect(of(type).isOfferable, isTrue, reason: type);
      }
    });
  });
}

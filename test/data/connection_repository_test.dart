import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/repo/connection_repository.dart';
import 'package:sure_companion/data/repo/settings_repository.dart';
import 'package:sure_companion/domain/server_address.dart';
import 'package:sure_companion/security/safe_logger.dart';
import 'package:sure_companion/security/secret_store.dart';

import '../support/app_env.dart';
import '../support/memory_secret_store.dart';

const _pin =
    'D4:2B:8C:A6:3F:FD:80:A3:32:A7:91:4F:2B:65:54:EC:'
    '32:8F:2B:7C:77:E0:9C:15:DC:7D:E0:60:F7:AB:0C:F2';

void main() {
  late AppEnv env;
  late MemorySecretStore store;
  late ConnectionRepository repo;
  setUp(() {
    env = AppEnv();
    store = env.store;
    repo = env.newConnectionRepository();
  });
  tearDown(() => env.dispose());

  test('empty storage gives empty settings and no key', () async {
    final s = await repo.load();
    expect(s.addresses, isEmpty);
    expect(s.pins, isEmpty);
    expect(s.familyId, isNull);
    expect(await repo.hasKey(), isFalse);
  });

  test(
    'settings survive a restart (a new repository on the same store)',
    () async {
      await repo.saveSettings(
        const ConnectionSettings(
          addresses: ['https://a.example.org', 'https://192.168.1.2'],
          pins: {'https://192.168.1.2': _pin},
          lastWorkingAddress: 'https://192.168.1.2',
        ),
      );
      await repo.saveKey(
        apiKey: 'k',
        familyId: 'f1',
        familyName: 'Test Family',
      );

      final again = env.newConnectionRepository();
      final s = await again.load();
      expect(s.addresses, ['https://a.example.org', 'https://192.168.1.2']);
      expect(s.pins, {'https://192.168.1.2': _pin});
      expect(s.checks[1].address!.pin, _pin);
      expect(s.checks[0].address!.pin, isNull);
      expect(s.lastWorkingAddress, 'https://192.168.1.2');
      expect(s.familyId, 'f1');
      expect(s.familyName, 'Test Family');
      expect(await again.readApiKey(), 'k');
    },
  );

  test('removeKey removes only the key', () async {
    await repo.saveSettings(
      const ConnectionSettings(addresses: ['https://a.example.org']),
    );
    await repo.saveKey(apiKey: 'k', familyId: 'f1', familyName: 'n');
    await repo.removeKey();
    expect(await repo.hasKey(), isFalse);
    final s = await repo.load();
    expect(s.addresses, ['https://a.example.org']);
    expect(s.familyId, 'f1');
  });

  test(
    'the key is not part of the settings object or its stored settings',
    () async {
      await repo.saveSettings(
        const ConnectionSettings(addresses: ['https://a.example.org']),
      );
      await repo.saveKey(
        apiKey: 'super-secret-key',
        familyId: 'f1',
        familyName: 'n',
      );
      for (final entry in store.values.entries) {
        if (entry.key != 'api_key') {
          expect(entry.value, isNot(contains('super-secret-key')));
        }
      }
    },
  );

  test('damaged stored data is treated as empty, not as a crash', () async {
    await env.settings.set('server_addresses', '{not json');
    final s = await repo.load();
    expect(s.addresses, isEmpty);
    expect(s.familyId, isNull);
  });

  test(
    'settings are stored in the database; the key stays in secure storage',
    () async {
      await repo.saveSettings(
        const ConnectionSettings(addresses: ['https://a.example.org']),
      );
      await repo.saveKey(apiKey: 'k', familyId: 'f1', familyName: 'n');
      final all = await SettingsRepository(env.holder).getAll();
      expect(all['family_id'], 'f1');
      expect(all['server_addresses'], contains('a.example.org'));
      expect(all.values.join(), isNot(contains('k"')));
      expect(store.values.keys, ['api_key'], reason: 'only the key is secret');
    },
  );

  group('importing what M1 kept in secure storage', () {
    const m1Settings =
        '{"addresses":["https://a.example.ts.net","http://192.168.1.2:3000"],'
        '"allowUnencrypted":true,"lastWorking":"http://192.168.1.2:3000"}';
    const m1Family = '{"id":"f1","name":"Test Family"}';

    test(
      'moves settings and family into the database, then deletes them',
      () async {
        store.values['server_settings'] = m1Settings;
        store.values['family'] = m1Family;
        store.values['api_key'] = 'k';

        final s = await repo.load();
        expect(s.addresses, [
          'https://a.example.ts.net',
          'http://192.168.1.2:3000',
        ]);
        expect(s.lastWorkingAddress, 'http://192.168.1.2:3000');
        expect(
          s.checks[1].isOk,
          isFalse,
          reason: 'an http address is kept in the list but never used',
        );
        expect(s.familyId, 'f1');
        expect(s.familyName, 'Test Family');

        expect(store.values.keys, ['api_key'], reason: 'old entries removed');
        expect(
          await repo.readApiKey(),
          'k',
          reason: 'the key is never touched',
        );
        expect(
          env.log.entries.map((e) => e.event),
          contains(LogEvent.legacySettingsImported),
        );

        // A second start reads from the database only.
        final again = await env.newConnectionRepository().load();
        expect(again.addresses, s.addresses);
        expect(again.familyId, 'f1');
      },
    );

    test('never overwrites what is already in the database', () async {
      await repo.saveSettings(
        const ConnectionSettings(addresses: ['https://new.example.org']),
      );
      store.values['server_settings'] = m1Settings;
      final s = await repo.load();
      expect(s.addresses, ['https://new.example.org']);
      expect(store.values.containsKey('server_settings'), isFalse);
    });

    test('a damaged old entry is dropped without a crash', () async {
      store.values['server_settings'] = '{not json';
      store.values['family'] = '[1]';
      final s = await repo.load();
      expect(s.addresses, isEmpty);
      expect(store.values, isEmpty);
    });

    test(
      'a failing secure storage keeps the old entries for next time',
      () async {
        store.values['server_settings'] = m1Settings;
        store.failing = true;
        await expectLater(repo.load(), throwsA(isA<SecretStoreException>()));
        store.failing = false;
        expect(store.values['server_settings'], m1Settings);
        expect((await repo.load()).addresses, hasLength(2));
      },
    );

    test('nothing to import: no event, no writes', () async {
      await repo.load();
      expect(
        env.log.entries.map((e) => e.event),
        isNot(contains(LogEvent.legacySettingsImported)),
      );
    });
  });

  test('a broken storage throws SecretStoreException', () async {
    store.failing = true;
    expect(repo.load(), throwsA(isA<SecretStoreException>()));
  });

  test('stored http addresses (from before HTTPS-only) are never used', () {
    const s = ConnectionSettings(
      addresses: ['https://a.example.org', 'http://192.168.1.2'],
      pins: {'http://192.168.1.2': _pin},
    );
    expect(s.checks[0].isOk, isTrue);
    expect(s.checks[1].rejection, AddressRejection.httpNotSupported);
  });

  group('trusted certificates (plan 9.2)', () {
    test('pins of removed addresses are not stored', () async {
      await repo.saveSettings(
        const ConnectionSettings(
          addresses: ['https://192.168.1.2'],
          pins: {'https://192.168.1.2': _pin, 'https://192.168.1.9': _pin},
        ),
      );
      final s = await env.newConnectionRepository().load();
      expect(s.pins, {'https://192.168.1.2': _pin});
    });

    test('a damaged or invalid stored pin trusts nothing', () async {
      await env.settings.setAll({
        'server_addresses': '["https://192.168.1.2","https://192.168.1.3"]',
        'server_certificates':
            '{"https://192.168.1.2":"AB:CD","https://192.168.1.3":7}',
      });
      var s = await repo.load();
      expect(s.pins, isEmpty);
      expect(s.checks.every((c) => c.address!.pin == null), isTrue);

      await env.settings.set('server_certificates', '{not json');
      s = await repo.load();
      expect(s.pins, isEmpty);
    });

    test('the old "allow unencrypted" setting is deleted on save', () async {
      await env.settings.set('allow_unencrypted', 'true');
      await repo.saveSettings(
        const ConnectionSettings(addresses: ['https://192.168.1.2']),
      );
      final all = await SettingsRepository(env.holder).getAll();
      expect(all.containsKey('allow_unencrypted'), isFalse);
    });
  });
}

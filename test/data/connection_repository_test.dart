import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/repo/connection_repository.dart';
import 'package:sure_companion/security/secret_store.dart';

import '../support/memory_secret_store.dart';

void main() {
  late MemorySecretStore store;
  late ConnectionRepository repo;
  setUp(() {
    store = MemorySecretStore();
    repo = ConnectionRepository(store);
  });

  test('empty storage gives empty settings and no key', () async {
    final s = await repo.load();
    expect(s.addresses, isEmpty);
    expect(s.allowUnencrypted, isFalse);
    expect(s.familyId, isNull);
    expect(await repo.hasKey(), isFalse);
  });

  test(
    'settings survive a restart (a new repository on the same store)',
    () async {
      await repo.saveSettings(
        const ConnectionSettings(
          addresses: ['https://a.example.ts.net', 'http://192.168.1.2:3000'],
          allowUnencrypted: true,
          lastWorkingAddress: 'http://192.168.1.2:3000',
        ),
      );
      await repo.saveKey(
        apiKey: 'k',
        familyId: 'f1',
        familyName: 'Test Family',
      );

      final again = ConnectionRepository(store);
      final s = await again.load();
      expect(s.addresses, [
        'https://a.example.ts.net',
        'http://192.168.1.2:3000',
      ]);
      expect(s.allowUnencrypted, isTrue);
      expect(s.lastWorkingAddress, 'http://192.168.1.2:3000');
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
    store.values['server_settings'] = '{not json';
    store.values['family'] = '[1,2]';
    final s = await repo.load();
    expect(s.addresses, isEmpty);
    expect(s.familyId, isNull);
  });

  test('a broken storage throws SecretStoreException', () async {
    store.failing = true;
    expect(repo.load(), throwsA(isA<SecretStoreException>()));
  });

  test('stored http addresses are re-checked against the rule on use', () {
    const s = ConnectionSettings(
      addresses: ['https://a.example.org', 'http://192.168.1.2'],
      allowUnencrypted: false,
    );
    expect(s.checks[0].isOk, isTrue);
    expect(s.checks[1].isOk, isFalse, reason: 'opt-in is off');
    expect(s.copyWith(allowUnencrypted: true).checks[1].isOk, isTrue);
  });
}

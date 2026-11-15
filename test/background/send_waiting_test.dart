// What the background check does to send, with the real wiring (SyncStack) and
// a fake server. Not tested with a real Sure.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/app/sync_stack.dart';
import 'package:sure_companion/background/send_waiting.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/state/connection_controller.dart';
import 'package:sure_companion/sync/queue_sync.dart';

import '../support/app_env.dart';
import '../support/fake_sure.dart';

void main() {
  late AppEnv env;
  late FakeSure sure;

  const draft = EntryDraft(
    type: EntryType.expense,
    accountId: 'a1',
    currency: 'EUR',
    amountCents: 1250,
    date: '2026-11-15',
    categoryId: 'c-food',
    name: 'Bread',
  );

  setUp(() async {
    env = AppEnv();
    sure = env.sure;
    sure
      ..setAccount('a1', 'Test Wallet', cents: 10000)
      ..setCategory('c-food', 'Food');
    // The app was set up earlier: key, address, family and accounts are stored.
    final first = env.newConnection();
    await first.load();
    await first.addAddress('https://sure.example.ts.net');
    expect(await first.submitKey(testKey), KeySubmitResult.success);
    await env.entries.createLocal(draft);
    sure.requests.clear();
  });
  tearDown(() => env.dispose());

  test(
    'SyncStack, the wiring main() and the background share, sends an entry',
    () async {
      final stack = SyncStack(
        api: sure.client(logger: env.log),
        secrets: env.store,
        database: env.holder,
      );
      final result = await sendWaitingWith(stack.connection, stack.sync);

      expect(result.keyProblem, isFalse);
      expect(sure.createCalls, hasLength(1));
      expect(await env.entries.countPending(), 0);
      stack.sync.dispose();
    },
  );

  test(
    'a fresh start (like a new background process) sends what waits',
    () async {
      final connection = env.newConnection();
      final result = await sendWaitingWith(connection, env.newSync(connection));

      expect(result.keyProblem, isFalse);
      expect(sure.createCalls, hasLength(1));
      expect(await env.entries.countPending(), 0);
    },
  );

  test('no network: not a key problem, and the entry stays', () async {
    sure.upHosts.clear();
    final connection = env.newConnection();
    final result = await sendWaitingWith(connection, env.newSync(connection));

    expect(connection.phase, ConnectionPhase.offline);
    expect(result.keyProblem, isFalse);
    expect(await env.entries.countPending(), 1);
  });

  test('a revoked key is a key problem, and the entry stays', () async {
    sure.validKeys.clear();
    final connection = env.newConnection();
    final result = await sendWaitingWith(connection, env.newSync(connection));

    expect(connection.phase, ConnectionPhase.keyRejected);
    expect(result.keyProblem, isTrue);
    expect(sure.createCalls, isEmpty);
    expect(await env.entries.countPending(), 1);
  });

  test(
    'another family at the address is a key problem, and nothing is sent',
    () async {
      sure.family = 'some-other-family';
      final connection = env.newConnection();
      final result = await sendWaitingWith(connection, env.newSync(connection));

      expect(connection.phase, ConnectionPhase.wrongFamily);
      expect(result.keyProblem, isTrue);
      expect(sure.createCalls, isEmpty);
      expect(await env.entries.countPending(), 1);
    },
  );

  test('a server error is not a key problem', () async {
    sure.failCreateCalls = 1;
    final connection = env.newConnection();
    final result = await sendWaitingWith(connection, env.newSync(connection));

    expect(result.keyProblem, isFalse);
    expect(await env.entries.countPending(), 1);
  });

  group('isKeyProblem', () {
    test('only key, family and permission problems count', () {
      for (final phase in ConnectionPhase.values) {
        final expected = {
          ConnectionPhase.noKey,
          ConnectionPhase.keyRejected,
          ConnectionPhase.forbidden,
          ConnectionPhase.wrongFamily,
        }.contains(phase);
        expect(isKeyProblem(phase, QueueStop.none), expected, reason: '$phase');
      }
    });

    test('a queue stopped by 401 or 403 counts, other stops do not', () {
      expect(
        isKeyProblem(ConnectionPhase.connected, QueueStop.unauthorized),
        isTrue,
      );
      expect(
        isKeyProblem(ConnectionPhase.connected, QueueStop.forbidden),
        isTrue,
      );
      for (final stop in [
        QueueStop.none,
        QueueStop.network,
        QueueStop.rateLimited,
        QueueStop.serverProblem,
      ]) {
        expect(
          isKeyProblem(ConnectionPhase.connected, stop),
          isFalse,
          reason: '$stop',
        );
      }
    });
  });
}

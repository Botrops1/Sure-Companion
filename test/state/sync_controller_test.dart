// The sync controller's own promises: it never throws, and it asks nothing of
// the server when nothing waits.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/repo/entries_repository.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/state/connection_controller.dart';
import 'package:sure_companion/state/sync_controller.dart';
import 'package:sure_companion/sync/accounts_sync.dart';
import 'package:sure_companion/sync/categories_sync.dart';
import 'package:sure_companion/sync/connection_service.dart';
import 'package:sure_companion/sync/entry_changes.dart';
import 'package:sure_companion/sync/lookups_sync.dart';
import 'package:sure_companion/sync/queue_sync.dart';
import 'package:sure_companion/sync/transactions_sync.dart';
import 'package:sure_companion/sync/server_data_sync.dart';

import '../support/app_env.dart';

/// A connection whose check blows up with something that is not a storage
/// error (which the real controller rethrows).
class _BrokenConnection extends ConnectionController {
  _BrokenConnection(super.repo, super.service, super.sync);

  int checks = 0;

  @override
  Future<void> checkConnection({
    bool force = false,
    bool refreshLookups = false,
  }) {
    checks++;
    return Future.error(StateError('the check broke'));
  }
}

void main() {
  late AppEnv env;
  late _BrokenConnection connection;
  late SyncController sync;

  setUp(() {
    env = AppEnv();
    final api = env.sure.client(logger: env.log);
    connection = _BrokenConnection(
      env.newConnectionRepository(),
      ConnectionService(api),
      ServerDataSync(
        AccountsSync(api, env.accounts, env.family, logger: env.log),
        CategoriesSync(api, env.categories, logger: env.log),
        LookupsSync(api, env.lookups, logger: env.log),
      ),
    );
    final uploader = env.newUploader();
    sync = SyncController(
      connection,
      env.entries,
      QueueSync(
        env.entries,
        env.accounts,
        env.categories,
        env.lookups,
        uploader,
        EntryChangeUploader(
          api,
          env.entries,
          uploader,
          env.newMerchantCreator(),
          env.newTagCreator(),
          logger: env.log,
        ),
        logger: env.log,
      ),
      uploader,
      TransactionsSync(
        api,
        env.accounts,
        env.family,
        env.entries,
        logger: env.log,
      ),
      logger: env.log,
    );
  });
  tearDown(() async {
    sync.dispose();
    await env.dispose();
  });

  test('appResumed() and refresh() never throw, even when the connection '
      'check breaks (nobody waits for them)', () async {
    await sync.appResumed();
    await sync.refresh();
    expect(connection.checks, 2);
    final text = env.log.entries.map((e) => e.format()).join('\n');
    expect(text, contains('uiError'));
    expect(text, contains('error=StateError'));
    expect(text, isNot(contains('the check broke')), reason: 'type only');
  });

  test('with nothing waiting a trigger costs nothing: no check, no request, '
      'no database change', () async {
    final repo = env.entries;
    var told = 0;
    repo.addListener(() => told++);
    await sync.syncNow();
    expect(connection.checks, 0);
    expect(env.sure.requests, isEmpty);
    expect(told, 0);
  });

  test('a failure while sending is logged by type and does not escape, and the '
      'entry stays', () async {
    final entry = await EntriesRepository(env.holder).createLocal(
      const EntryDraft(
        type: EntryType.expense,
        accountId: 'a1',
        currency: 'EUR',
        amountCents: 100,
        date: '2026-11-13',
        categoryId: 'c1',
        name: 'x',
      ),
    );
    // openSession() on the broken connection throws a StateError.
    await sync.syncNow();
    expect(sync.isSyncing, isFalse);
    expect(
      (await env.entries.byId(entry.localId))!.syncState,
      SyncState.pendingCreate,
    );
  });

  test('a certificate or http-address problem marks entries as not sent '
      '(nothing was sent), not as a server problem', () {
    for (final phase in [
      ConnectionPhase.certificateProblem,
      ConnectionPhase.insecureAddress,
    ]) {
      expect(
        SyncController.notConnectedCode(phase),
        EntryError.offline,
        reason: phase.name,
      );
    }
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/data.dart';
import 'package:uuid/uuid.dart';
import 'package:sure_companion/data/db/database_holder.dart';
import 'package:sure_companion/data/repo/drafts_repository.dart';
import 'package:sure_companion/data/repo/entries_repository.dart';
import 'package:sure_companion/data/repo/notification_rules_repository.dart';
import 'package:sure_companion/domain/draft.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/notification_mask.dart';
import 'package:sure_companion/domain/transfer.dart';

import '../support/test_database.dart';

const content = DraftContent(
  type: EntryType.expense,
  date: '2026-11-18',
  amountCents: 1250,
  currency: 'EUR',
  accountId: 'acc-1',
  categoryId: 'cat-1',
  newMerchantName: 'Test Shop',
  note: 'Bread',
  tagIds: ['t1'],
);

CapturedDraft captured(String captureId, {int? cents = 1250}) => CapturedDraft(
  captureId: captureId,
  content: DraftContent(
    type: EntryType.expense,
    date: '2026-11-18',
    amountCents: cents,
    currency: cents == null ? null : 'EUR',
  ),
  sourceApp: 'com.example.testwallet',
  sourceText: 'Test Shop\n€12.50 with Visa',
);

void main() {
  late DatabaseHolder holder;
  late DraftsRepository drafts;
  late EntriesRepository entries;
  var now = DateTime(2026, 11, 18, 9);
  setUp(() {
    now = DateTime(2026, 11, 18, 9);
    holder = memoryHolder();
    drafts = DraftsRepository(holder, clock: () => now);
    entries = EntriesRepository(holder, clock: () => now);
  });

  test('a draft from the form keeps everything it was given', () async {
    final id = await drafts.create(content);
    final d = (await drafts.byId(id))!;
    expect(d.origin, DraftOrigin.form);
    expect(d.content.amountCents, 1250);
    expect(d.content.currency, 'EUR');
    expect(d.content.accountId, 'acc-1');
    expect(d.content.categoryId, 'cat-1');
    expect(d.content.newMerchantName, 'Test Shop');
    expect(d.content.note, 'Bread');
    expect(d.content.tagIds, ['t1']);
    expect(d.sourceText, isNull);
  });

  test('issue #69: a draft keeps an unfinished split between accounts, also '
      'parts that do not add up yet and rows still empty', () async {
    const parts = [
      DraftSplitPart(id: 'acc-1', amountCents: 600, currency: 'EUR'),
      DraftSplitPart(id: 'acc-2', amountCents: 300, currency: 'EUR'),
      DraftSplitPart(),
    ];
    final id = await drafts.create(
      const DraftContent(
        type: EntryType.expense,
        date: '2026-11-18',
        accountId: 'acc-1',
        amountCents: 1000,
        currency: 'EUR',
        accountSplit: parts,
      ),
    );
    final d = (await drafts.byId(id))!;
    expect(d.content.amountCents, 1000, reason: 'the total');
    expect(d.content.accountSplit, parts);

    // Taking the split away again.
    await drafts.update(
      id,
      const DraftContent(type: EntryType.expense, date: '2026-11-18'),
    );
    expect((await drafts.byId(id))!.content.accountSplit, isNull);
  });

  test('a damaged account split reads as no split, the draft still opens', () {
    expect(DraftSplitPart.decode('not json', 'account_id'), isNull);
    expect(DraftSplitPart.decode('{"a":1}', 'account_id'), isNull);
    expect(
      DraftSplitPart.decode('[{"account_id":"acc-1"}]', 'account_id'),
      isNull,
      reason: 'one part is no split',
    );
    expect(
      DraftSplitPart.decode(
        '[{"account_id":"acc-1","amount_cents":-5,"currency":"EUR"},{}]',
        'account_id',
      ),
      const [DraftSplitPart(id: 'acc-1'), DraftSplitPart()],
    );
  });

  test('only the date is needed', () async {
    final id = await drafts.create(
      const DraftContent(type: EntryType.income, date: '2026-11-18'),
    );
    final d = (await drafts.byId(id))!;
    expect(d.content.type, EntryType.income);
    expect(d.content.amountCents, isNull);
    expect(d.content.accountId, isNull);
  });

  test('a transfer draft keeps no category, merchant or tags', () async {
    final id = await drafts.create(
      const DraftContent(
        type: EntryType.transferOut,
        date: '2026-11-18',
        accountId: 'acc-1',
        toAccountId: 'acc-2',
        categoryId: 'cat-1',
        tagIds: ['t1'],
      ),
    );
    final d = (await drafts.byId(id))!;
    expect(d.content.toAccountId, 'acc-2');
    expect(d.content.categoryId, isNull);
    expect(d.content.tagIds, isEmpty);
  });

  test('newest first; update and delete', () async {
    final first = await drafts.create(content);
    now = now.add(const Duration(minutes: 1));
    final second = await drafts.create(
      const DraftContent(type: EntryType.expense, date: '2026-11-17'),
    );
    expect([for (final d in await drafts.loadAll()) d.id], [second, first]);

    expect(
      await drafts.update(
        first,
        const DraftContent(
          type: EntryType.expense,
          date: '2026-11-16',
          amountCents: 99,
          currency: 'EUR',
        ),
      ),
      isTrue,
    );
    final changed = (await drafts.byId(first))!;
    expect(changed.content.date, '2026-11-16');
    expect(changed.content.amountCents, 99);
    expect(changed.content.categoryId, isNull);

    await drafts.delete(first);
    expect(await drafts.byId(first), isNull);
    expect(await drafts.update(first, content), isFalse);
  });

  test('notification captures: one transaction, never twice', () async {
    expect(await drafts.addCaptured([captured('c-1'), captured('c-2')]), 2);
    // The same captures again (the app crashed before deleting the files) and
    // a duplicate inside one batch.
    expect(
      await drafts.addCaptured([
        captured('c-1'),
        captured('c-3'),
        captured('c-3'),
      ]),
      1,
    );
    final all = await drafts.loadAll();
    expect(all, hasLength(3));
    expect(all.every((d) => d.fromNotification), isTrue);
    expect(all.first.sourceText, 'Test Shop\n€12.50 with Visa');
    expect(all.first.sourceApp, 'com.example.testwallet');
  });

  test('the notification text is cut to 1000 characters', () async {
    await drafts.addCaptured([
      CapturedDraft(
        captureId: 'c-long',
        content: const DraftContent(
          type: EntryType.expense,
          date: '2026-11-18',
        ),
        sourceApp: 'com.example.testbank',
        sourceText: 'x' * 1500,
      ),
    ]);
    expect((await drafts.loadAll()).single.sourceText!.length, 1000);
  });

  test('examples for the mask editor are the app\'s own texts', () async {
    await drafts.addCaptured([captured('c-1')]);
    await drafts.create(content);
    expect(await drafts.sourceTextsOf('com.example.testwallet'), [
      'Test Shop\n€12.50 with Visa',
    ]);
    expect(await drafts.sourceTextsOf('com.example.other'), isEmpty);
  });

  test('saving the entry removes the draft in the same step', () async {
    final id = await drafts.create(content);
    final entry = await entries.createLocal(
      const EntryDraft(
        type: EntryType.expense,
        accountId: 'acc-1',
        currency: 'EUR',
        amountCents: 1250,
        date: '2026-11-18',
        categoryId: 'cat-1',
        name: 'Bread',
      ),
      removeDraftId: id,
    );
    expect(entry.syncState, SyncState.pendingCreate);
    expect(await drafts.byId(id), isNull);
  });

  test('saving a transfer removes its draft in the same step', () async {
    final id = await drafts.create(
      const DraftContent(type: EntryType.transferOut, date: '2026-11-18'),
    );
    await entries.createTransferLocal(
      const TransferDraft(
        fromAccountId: 'acc-1',
        toAccountId: 'acc-2',
        currency: 'EUR',
        amountCents: 500,
        date: '2026-11-18',
        outName: 'To savings',
        inName: 'From wallet',
      ),
      removeDraftId: id,
    );
    expect(await drafts.byId(id), isNull);
  });

  test('a failed entry write keeps the draft (one transaction)', () async {
    final id = await drafts.create(content);
    // Every new entry gets the same id, so the second insert fails.
    final failing = EntriesRepository(
      holder,
      uuid: _SameUuid(),
      clock: () => now,
    );
    const entry = EntryDraft(
      type: EntryType.expense,
      accountId: 'acc-1',
      currency: 'EUR',
      amountCents: 1250,
      date: '2026-11-18',
      categoryId: 'cat-1',
      name: 'Bread',
    );
    await failing.createLocal(entry);
    await expectLater(
      failing.createLocal(entry, removeDraftId: id),
      throwsA(anything),
    );
    expect(await drafts.byId(id), isNotNull, reason: 'nothing was lost');
  });

  test('a draft id that is gone is harmless', () async {
    await entries.createLocal(
      const EntryDraft(
        type: EntryType.expense,
        accountId: 'acc-1',
        currency: 'EUR',
        amountCents: 1,
        date: '2026-11-18',
        categoryId: 'cat-1',
        name: 'x',
      ),
      removeDraftId: 'no-such-draft',
    );
    expect(await entries.loadNotSynced(), hasLength(1));
  });

  group('notification rules', () {
    late NotificationRulesRepository rules;
    setUp(() => rules = NotificationRulesRepository(holder, clock: () => now));

    test('apps: add once, switch, remove with their masks', () async {
      await rules.addApp('com.example.testbank', 'Test Bank');
      await rules.addApp('com.example.testbank', 'Renamed');
      var apps = await rules.loadApps();
      expect(apps.single.label, 'Test Bank');
      expect(apps.single.reminderDrafts, isTrue);

      await rules.setReminderDrafts('com.example.testbank', false);
      apps = await rules.loadApps();
      expect(apps.single.reminderDrafts, isFalse);

      await rules.createMask(
        'com.example.testbank',
        const NotificationMaskDraft(
          type: EntryType.expense,
          textPattern: 'paid {amount}',
        ),
      );
      await rules.removeApp('com.example.testbank');
      expect(await rules.loadApps(), isEmpty);
      expect(await rules.loadMasks(), isEmpty);
    });

    test('masks: in order per app, blanks are none, update, delete', () async {
      final a = await rules.createMask(
        'com.example.testbank',
        const NotificationMaskDraft(
          type: EntryType.expense,
          titlePattern: '  ',
          textPattern: ' paid {amount} ',
        ),
      );
      final b = await rules.createMask(
        'com.example.testbank',
        const NotificationMaskDraft(
          type: EntryType.income,
          textPattern: 'received {amount}',
          accountId: 'acc-1',
        ),
      );
      final c = await rules.createMask(
        'com.example.testwallet',
        const NotificationMaskDraft(
          type: EntryType.expense,
          titlePattern: '{merchant}',
        ),
      );
      final masks = await rules.loadMasks();
      final byId = {for (final m in masks) m.id: m};
      expect(byId[a]!.titlePattern, isNull);
      expect(byId[a]!.textPattern, 'paid {amount}');
      expect(byId[a]!.position, 0);
      expect(byId[b]!.position, 1);
      expect(byId[b]!.type, EntryType.income);
      expect(byId[b]!.accountId, 'acc-1');
      expect(byId[c]!.position, 0);

      expect(
        await rules.updateMask(
          a,
          const NotificationMaskDraft(
            type: EntryType.expense,
            textPattern: 'spent {amount}',
          ),
        ),
        isTrue,
      );
      await rules.deleteMask(b);
      final after = await rules.loadMasks();
      expect(after.map((m) => m.id), unorderedEquals([a, c]));
      expect(after.firstWhere((m) => m.id == a).textPattern, 'spent {amount}');
    });
  });
}

class _SameUuid extends Uuid {
  _SameUuid();

  @override
  String v4({Map<String, dynamic>? options, V4Options? config}) =>
      '00000000-0000-4000-8000-000000000001';
}

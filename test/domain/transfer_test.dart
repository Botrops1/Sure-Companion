import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/transfer.dart';

Entry half(
  String id,
  EntryType type, {
  String? group = 'g1',
  SyncState state = SyncState.pendingCreate,
  String? error,
  DateTime? since,
  String name = 'Transfer to Test Savings',
  String account = 'a1',
  String? readOnly,
}) => Entry(
  localId: id,
  type: type,
  accountId: account,
  amountCents: 5000,
  currency: 'EUR',
  date: '2026-11-13',
  name: name,
  syncState: state,
  attempt: SendAttempt.none,
  createdAt: DateTime.utc(2026, 11, 13, 9),
  transferGroupId: group,
  lastError: error,
  unsyncedSince: since,
  readOnlyReason: readOnly,
);

void main() {
  group('transferHalfNames', () {
    test('without a note the halves are named like Sure names its own', () {
      final n = transferHalfNames(
        note: '  ',
        fromName: 'Test Wallet',
        toName: 'Test Savings',
      );
      expect(n.out, 'Transfer to Test Savings');
      expect(n.into, 'Transfer from Test Wallet');
    });

    test('a note is the name of both halves', () {
      final n = transferHalfNames(note: ' Rent ', fromName: 'A', toName: 'B');
      expect(n.out, 'Rent');
      expect(n.into, 'Rent');
    });
  });

  group('Entry', () {
    test('a transfer half has a direction like an expense or an income', () {
      expect(half('o', EntryType.transferOut).isCredit, isFalse);
      expect(half('i', EntryType.transferIn).isCredit, isTrue);
      expect(half('i', EntryType.transferIn).signedCents, 5000);
      expect(half('o', EntryType.transferOut).signedCents, -5000);
      expect(half('o', EntryType.transferOut).isTransferHalf, isTrue);
      expect(half('x', EntryType.expense, group: null).isTransferHalf, isFalse);
    });
  });

  group('Transfer', () {
    final out = half('o', EntryType.transferOut);
    final into = half('i', EntryType.transferIn, account: 'a2');

    test('both halves: complete and editable', () {
      final t = transferOf('g1', [into, out]);
      expect(t.out, same(out));
      expect(t.into, same(into));
      expect(t.complete, isTrue);
      expect(t.canEdit, isTrue);
      expect(t.amountCents, 5000);
    });

    test('one half left: not complete, not editable', () {
      final t = transferOf('g1', [out]);
      expect(t.complete, isFalse);
      expect(t.canEdit, isFalse);
      expect(t.into, isNull);
    });

    test('a half that is being deleted makes the transfer not editable', () {
      final t = transferOf('g1', [
        out,
        half('i', EntryType.transferIn, state: SyncState.pendingDelete),
      ]);
      expect(t.canEdit, isFalse);
    });

    test('focus is the half with a problem, else one that waits, else the '
        'first', () {
      final problem = half(
        'i',
        EntryType.transferIn,
        state: SyncState.needsAttention,
        error: EntryError.conflict,
      );
      expect(transferOf('g1', [out, problem]).focus, same(problem));
      final synced = half('o2', EntryType.transferOut, state: SyncState.synced);
      expect(transferOf('g1', [synced, into]).focus, same(into));
      final both = transferOf('g1', [
        synced,
        half('i2', EntryType.transferIn, state: SyncState.synced),
      ]);
      expect(both.focus, same(synced));
    });

    test('unsyncedSince is the oldest half that the server does not have', () {
      final t = transferOf('g1', [
        half(
          'o',
          EntryType.transferOut,
          state: SyncState.synced,
          since: DateTime.utc(2026, 1, 1),
        ),
        half('i', EntryType.transferIn, since: DateTime.utc(2026, 11, 13, 10)),
      ]);
      expect(t.unsyncedSince, DateTime.utc(2026, 11, 13, 10));
    });

    test('typedNote is null for Sure-style default names and the text for a '
        'note', () {
      expect(
        transferOf('g1', [
          out,
        ]).typedNote(fromName: 'Test Wallet', toName: 'Test Savings'),
        isNull,
      );
      expect(
        transferOf('g1', [
          half('o', EntryType.transferOut, name: 'Rent'),
        ]).typedNote(fromName: 'Test Wallet', toName: 'Test Savings'),
        'Rent',
      );
      // A look at another name (the one the server holds).
      expect(
        transferOf('g1', [out]).typedNote(
          fromName: 'Test Wallet',
          toName: 'Test Savings',
          name: 'Edited in the web',
        ),
        'Edited in the web',
      );
    });
  });

  group('default names', () {
    test('isDefaultTransferName only matches Sure-style names of known '
        'accounts', () {
      const accounts = ['Test Wallet', 'Test Savings'];
      expect(
        isDefaultTransferName('Transfer to Test Savings', accounts),
        isTrue,
      );
      expect(
        isDefaultTransferName('Transfer from Test Wallet', accounts),
        isTrue,
      );
      // A note of the user that only starts the same way is a note.
      expect(isDefaultTransferName('Transfer to landlord', accounts), isFalse);
      expect(isDefaultTransferName('Rent', accounts), isFalse);
    });

    test('with both halves on the phone, the note is found from the halves '
        'themselves, so a renamed account changes nothing', () {
      final defaults = transferOf('g1', [
        half('o', EntryType.transferOut, name: 'Transfer to Old Name'),
        half(
          'i',
          EntryType.transferIn,
          name: 'Transfer from Other Old Name',
          account: 'a2',
        ),
      ]);
      expect(defaults.typedNote(fromName: 'New', toName: 'Newer'), isNull);
      final typed = transferOf('g1', [
        half('o', EntryType.transferOut, name: 'Transfer to landlord'),
        half(
          'i',
          EntryType.transferIn,
          name: 'Transfer to landlord',
          account: 'a2',
        ),
      ]);
      expect(
        typed.typedNote(fromName: 'A', toName: 'B'),
        'Transfer to landlord',
      );
    });
  });

  group('groupTransfers', () {
    test('puts the halves of a transfer into one line at the first half, '
        'keeping the order', () {
      final e1 = half('e1', EntryType.expense, group: null);
      final o = half('o', EntryType.transferOut);
      final e2 = half('e2', EntryType.income, group: null);
      final i = half('i', EntryType.transferIn, account: 'a2');
      final items = groupTransfers([e1, o, e2, i]);
      expect(items, hasLength(3));
      expect(items[0].entry, same(e1));
      expect(items[1].transfer!.groupId, 'g1');
      expect(items[1].transfer!.complete, isTrue);
      expect(items[2].entry, same(e2));
      expect(items[1].localIds, ['o', 'i']);
    });

    test('a half whose partner is not in the list is a transfer with one '
        'half', () {
      final items = groupTransfers([half('i', EntryType.transferIn)]);
      expect(items.single.transfer!.complete, isFalse);
    });

    test('a half that is already synced next to one that waits is found '
        'through halvesOf, so the transfer is complete', () {
      final waiting = half('i', EntryType.transferIn, account: 'a2');
      final synced = half('o', EntryType.transferOut, state: SyncState.synced);
      final items = groupTransfers(
        [waiting],
        halvesOf: {
          'g1': [synced, waiting],
        },
      );
      expect(items, hasLength(1));
      expect(items.single.transfer!.complete, isTrue);
      expect(items.single.transfer!.out, same(synced));
    });

    test('an entry with a group id that is not a transfer half stays an '
        'ordinary entry', () {
      final items = groupTransfers([half('x', EntryType.expense)]);
      expect(items.single.entry, isNotNull);
    });
  });

  group('dayTotals (issue #101)', () {
    Entry plain(
      String id,
      EntryType type,
      int cents, {
      String currency = 'EUR',
    }) => Entry(
      localId: id,
      type: type,
      accountId: 'a1',
      amountCents: cents,
      currency: currency,
      date: '2026-11-13',
      name: 'Test $id',
      syncState: SyncState.synced,
      attempt: SendAttempt.none,
      createdAt: DateTime.utc(2026, 11, 13, 9),
    );

    test(
      'income plus, expenses minus, per currency in order of appearance',
      () {
        final totals = dayTotals([
          ListItem.entry(plain('a', EntryType.expense, 1250)),
          ListItem.entry(plain('b', EntryType.expense, 700, currency: 'USD')),
          ListItem.entry(plain('c', EntryType.income, 5000)),
        ]);
        expect(totals, {'EUR': 3750, 'USD': -700});
        expect(totals.keys, ['EUR', 'USD']);
      },
    );

    test('transfers are left out; nothing to add is an empty map', () {
      final pair = groupTransfers([
        half('out', EntryType.transferOut),
        half('in', EntryType.transferIn, account: 'a2'),
      ]);
      expect(pair.single.transfer, isNotNull);
      expect(dayTotals(pair), isEmpty);
      expect(
        dayTotals([
          ...pair,
          ListItem.entry(plain('a', EntryType.expense, 300)),
        ]),
        {'EUR': -300},
      );
    });
  });
}

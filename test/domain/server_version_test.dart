import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/money.dart';
import 'package:sure_companion/domain/server_version.dart';

ServerVersion version({
  String date = '2026-11-13',
  int cents = 1250,
  bool income = false,
  String name = 'Bread',
  String account = 'a1',
  String? category = 'c-food',
  String? merchant,
  List<String> tags = const [],
}) => ServerVersion(
  date: date,
  amountCents: cents,
  income: income,
  currency: 'EUR',
  name: name,
  accountId: account,
  categoryId: category,
  merchantId: merchant,
  tagIds: tags,
);

Entry entry({
  EntryType type = EntryType.expense,
  int cents = 1250,
  String account = 'a1',
  String? category = 'c-food',
  String name = 'Bread',
  String? baseSnapshot,
  String? readOnly,
  SyncState state = SyncState.synced,
}) => Entry(
  localId: 'l1',
  type: type,
  accountId: account,
  amountCents: cents,
  currency: 'EUR',
  date: '2026-11-13',
  categoryId: category,
  name: name,
  syncState: state,
  attempt: SendAttempt.none,
  createdAt: DateTime.utc(2026, 11, 13),
  baseSnapshot: baseSnapshot,
  readOnlyReason: readOnly,
);

void main() {
  group('ServerVersion.sameAs (plan 7: the fields that are compared)', () {
    test('equal versions are the same; the order of tags does not matter', () {
      expect(version().sameAs(version()), isTrue);
      expect(
        version(tags: ['t1', 't2']).sameAs(version(tags: ['t2', 't1'])),
        isTrue,
      );
    });

    test('every field of the plan counts: amount, date, account, name, '
        'category, merchant, tags (and the direction)', () {
      expect(version().sameAs(version(cents: 1251)), isFalse);
      expect(version().sameAs(version(date: '2026-11-14')), isFalse);
      expect(version().sameAs(version(account: 'a2')), isFalse);
      expect(version().sameAs(version(name: 'Rolls')), isFalse);
      expect(version().sameAs(version(category: 'c-pay')), isFalse);
      expect(version().sameAs(version(category: null)), isFalse);
      expect(version().sameAs(version(merchant: 'm1')), isFalse);
      expect(version().sameAs(version(tags: ['t1'])), isFalse);
      expect(
        version(tags: ['t1']).sameAs(version(tags: ['t1', 't2'])),
        isFalse,
      );
      expect(version().sameAs(version(income: true)), isFalse);
    });
  });

  group('ServerVersion.fromJsonText', () {
    test('round trip through the stored text', () {
      final v = version(merchant: 'm1', tags: ['t1', 't2'], category: null);
      final back = ServerVersion.fromJsonText(jsonEncode(v.toMap()))!;
      expect(back.sameAs(v), isTrue);
    });

    test('text that is not a snapshot gives null, not a crash', () {
      expect(ServerVersion.fromJsonText(null), isNull);
      expect(ServerVersion.fromJsonText('not json'), isNull);
      expect(ServerVersion.fromJsonText('[]'), isNull);
      expect(ServerVersion.fromJsonText('{"date":"x"}'), isNull);
      expect(
        ServerVersion.fromJsonText(
          '{"date":"2026-11-13","amount_cents":"12","type":"expense",'
          '"currency":"EUR","name":"x","account_id":"a"}',
        ),
        isNull,
        reason: 'the amount must be a whole number',
      );
    });
  });

  group('Entry.matches', () {
    test('merchant and tags count since M6 (the phone edits them)', () {
      expect(entry().matches(version(merchant: 'm1', tags: ['t1'])), isFalse);
      expect(entry().matches(version()), isTrue);
    });

    test('type, amount, account, category and name do', () {
      expect(entry().matches(version()), isTrue);
      expect(entry(type: EntryType.income).matches(version()), isFalse);
      expect(entry(cents: 1).matches(version()), isFalse);
      expect(entry(account: 'a2').matches(version()), isFalse);
      expect(entry(category: 'c-pay').matches(version()), isFalse);
      expect(entry(name: 'Rolls').matches(version()), isFalse);
    });
  });

  group('Entry rules', () {
    test('what can be edited (plan 6.5)', () {
      expect(entry().canEdit, isTrue);
      expect(entry(readOnly: EntryReadOnly.split).canEdit, isFalse);
      expect(entry(readOnly: EntryReadOnly.webTransfer).canEdit, isFalse);
      expect(entry(state: SyncState.pendingDelete).canEdit, isFalse);
      expect(entry(state: SyncState.needsAttention).canEdit, isTrue);
    });

    test('"waiting" is a create, a change or a delete', () {
      expect(entry(state: SyncState.pendingCreate).isWaiting, isTrue);
      expect(entry(state: SyncState.pendingUpdate).isWaiting, isTrue);
      expect(entry(state: SyncState.pendingDelete).isWaiting, isTrue);
      expect(entry(state: SyncState.synced).isWaiting, isFalse);
      expect(entry(state: SyncState.needsAttention).isWaiting, isFalse);
    });

    test('the id a create carries: the local id, or the fresh one after a '
        'move', () {
      expect(entry().sendId, 'l1');
      final moved = Entry(
        localId: 'l1',
        type: EntryType.expense,
        accountId: 'a2',
        amountCents: 1,
        currency: 'EUR',
        date: '2026-11-13',
        name: 'x',
        syncState: SyncState.pendingCreate,
        attempt: SendAttempt.none,
        createdAt: DateTime.utc(2026),
        externalId: 'fresh',
      );
      expect(moved.sendId, 'fresh');
    });

    test('which problems need a screen of their own, which "try again"', () {
      for (final code in [
        EntryError.conflict,
        EntryError.goneOnServer,
        EntryError.deleteConflict,
        EntryError.differsFromServer,
        EntryError.accountGone,
        EntryError.categoryGone,
      ]) {
        expect(EntryError.needsResolving(code), isTrue, reason: code);
      }
      for (final code in [
        EntryError.serverError,
        EntryError.serverErrorUpdate,
        EntryError.serverErrorDelete,
        'validation_failed',
        null,
      ]) {
        expect(EntryError.needsResolving(code), isFalse, reason: '$code');
      }
      expect(
        EntryError.isServerErrorStop(EntryError.serverErrorDelete),
        isTrue,
      );
      expect(EntryError.isServerErrorStop(EntryError.conflict), isFalse);
    });
  });

  test('MoneyFormat.editable: what the amount field starts with', () {
    expect(MoneyFormat('de').editable(const Money(1250, 'EUR')), '12,50');
    expect(MoneyFormat('en').editable(const Money(1250, 'EUR')), '12.50');
    expect(MoneyFormat('de').editable(const Money(123456, 'EUR')), '1234,56');
    expect(MoneyFormat('de').editable(const Money(5, 'EUR')), '0,05');
    expect(MoneyFormat('de').editable(const Money(1500, 'JPY')), '1500');
  });
}

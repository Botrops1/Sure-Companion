import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/db/database_holder.dart';
import 'package:sure_companion/data/repo/drafts_repository.dart';
import 'package:sure_companion/data/repo/notification_rules_repository.dart';
import 'package:sure_companion/data/repo/settings_repository.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/notification_mask.dart';
import 'package:sure_companion/security/notification_reader.dart';
import 'package:sure_companion/security/safe_logger.dart';
import 'package:sure_companion/state/notification_reader_controller.dart';

import '../support/fake_notification_reader.dart';
import '../support/test_database.dart';

const wallet = 'com.example.testwallet';
const bank = 'com.example.testbank';

NotificationCapture capture(
  String id, {
  String package = wallet,
  String title = 'Test Shop',
  String text = '€12.50 with Visa •••• 1234',
  DateTime? at,
}) => NotificationCapture(
  id: id,
  package: package,
  postedAt: at ?? DateTime(2026, 11, 18, 14, 32),
  title: title,
  text: text,
);

NotificationMask mask(
  String package, {
  String? title,
  String? text,
  EntryType type = EntryType.expense,
  String? accountId,
  String? categoryId,
}) => NotificationMask(
  id: 'm-$package',
  package: package,
  position: 0,
  type: type,
  titlePattern: title,
  textPattern: text,
  accountId: accountId,
  categoryId: categoryId,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('draftsFromCaptures', () {
    const apps = [
      WatchedApp(package: wallet, label: 'Wallet', reminderDrafts: true),
      WatchedApp(package: bank, label: 'Bank', reminderDrafts: false),
    ];

    test('a matching message gives amount, merchant, type, account', () {
      final drafts = draftsFromCaptures(
        [capture('c-1')],
        apps: apps,
        masks: [
          mask(
            wallet,
            title: '{merchant}',
            text: '{amount} with *',
            accountId: 'acc-1',
            categoryId: 'cat-1',
          ),
        ],
        currencyOfAccount: (_) => 'EUR',
        familyCurrency: 'EUR',
      );
      final d = drafts.single;
      expect(d.captureId, 'c-1');
      expect(d.sourceApp, wallet);
      expect(d.sourceText, 'Test Shop\n€12.50 with Visa •••• 1234');
      expect(d.content.date, '2026-11-18');
      expect(d.content.type, EntryType.expense);
      expect(d.content.amountCents, 1250);
      expect(d.content.currency, 'EUR');
      expect(d.content.newMerchantName, 'Test Shop');
      expect(d.content.accountId, 'acc-1');
      expect(d.content.categoryId, 'cat-1');
    });

    test('currency: the text, else the mask account, else the family', () {
      List<String?> currencies(String text, {String? accountId}) => [
        for (final d in draftsFromCaptures(
          [capture('c', text: text)],
          apps: apps,
          masks: [mask(wallet, text: '{amount}', accountId: accountId)],
          currencyOfAccount: (_) => 'CHF',
          familyCurrency: 'USD',
        ))
          d.content.currency,
      ];
      expect(currencies('paid 5,00 €'), ['EUR']);
      expect(currencies('paid 5,00', accountId: 'acc-ch'), ['CHF']);
      expect(currencies('paid 5,00'), ['USD']);
    });

    test('an income mask makes an income draft', () {
      final d = draftsFromCaptures(
        [capture('c', package: bank, text: 'Received 100,00 EUR')],
        apps: apps,
        masks: [mask(bank, text: 'received {amount}', type: EntryType.income)],
        currencyOfAccount: (_) => null,
        familyCurrency: 'EUR',
      ).single;
      expect(d.content.type, EntryType.income);
      expect(d.content.amountCents, 10000);
    });

    test('no match: a date-only reminder, or nothing, per app', () {
      final drafts = draftsFromCaptures(
        [
          capture('c-1', text: 'Your card was added'),
          capture('c-2', package: bank, text: 'New offer for you'),
        ],
        apps: apps,
        masks: [mask(wallet, text: 'paid {amount}')],
        currencyOfAccount: (_) => null,
        familyCurrency: 'EUR',
      );
      final d = drafts.single;
      expect(d.captureId, 'c-1');
      expect(d.content.amountCents, isNull);
      expect(d.content.currency, isNull);
      expect(d.content.date, '2026-11-18');
      expect(d.sourceText, 'Test Shop\nYour card was added');
    });

    test('an app that is not watched any more makes nothing', () {
      expect(
        draftsFromCaptures(
          [capture('c', package: 'com.example.other')],
          apps: apps,
          masks: const [],
          currencyOfAccount: (_) => null,
          familyCurrency: 'EUR',
        ),
        isEmpty,
      );
    });

    test('an amount that cannot be one keeps no amount', () {
      final d = draftsFromCaptures(
        [capture('c', text: 'paid 12,50 JPY')],
        apps: apps,
        masks: [mask(wallet, text: 'paid {amount}')],
        currencyOfAccount: (_) => null,
        familyCurrency: 'EUR',
      ).single;
      expect(d.content.amountCents, isNull);
      expect(d.content.currency, isNull);
    });
  });

  group('NotificationReaderController', () {
    late DatabaseHolder holder;
    late FakeNotificationReader reader;
    late NotificationRulesRepository rules;
    late DraftsRepository drafts;
    late SettingsRepository settings;
    late SafeLogger log;
    late NotificationReaderController controller;

    setUp(() {
      holder = memoryHolder();
      reader = FakeNotificationReader();
      rules = NotificationRulesRepository(holder);
      drafts = DraftsRepository(holder);
      settings = SettingsRepository(holder);
      log = SafeLogger();
      controller = NotificationReaderController(
        reader,
        rules,
        drafts,
        settings,
        currencyOfAccount: (_) => null,
        familyCurrency: () => 'EUR',
        log: log,
      );
    });
    tearDown(() => controller.dispose());

    test('off by default: nothing watched, listener off', () async {
      await controller.start();
      expect(controller.enabled, isFalse);
      expect(reader.enabled, isFalse);
      expect(reader.watched, isEmpty);
    });

    test(
      'switching on enables the listener for the watched apps only',
      () async {
        await controller.start();
        await controller.addApp(
          const InstalledApp(package: wallet, label: 'Wallet'),
        );
        await controller.setEnabled(true);
        expect(
          await settings.get(NotificationReaderController.settingKey),
          'on',
        );
        expect(reader.enabled, isTrue);
        expect(reader.watched, [wallet]);
        expect(controller.apps.single.package, wallet);
      },
    );

    test('captures become drafts, then the files are deleted', () async {
      await rules.addApp(wallet, 'Wallet');
      await rules.createMask(
        wallet,
        const NotificationMaskDraft(
          type: EntryType.expense,
          titlePattern: '{merchant}',
          textPattern: '{amount} with *',
        ),
      );
      await controller.setEnabled(true);
      await controller.start();
      reader.post(capture('c-1'));
      reader.post(capture('c-2', title: 'Test Cafe', text: '€3.20 with Visa'));
      expect(await controller.importNow(), 2);
      expect(reader.waiting, isEmpty);
      final list = await drafts.loadAll();
      expect(
        list.map((d) => d.content.amountCents),
        unorderedEquals([1250, 320]),
      );
      expect(
        list.map((d) => d.content.newMerchantName),
        unorderedEquals(['Test Shop', 'Test Cafe']),
      );
      expect(
        log.entries.where(
          (e) => e.event == LogEvent.notificationCapturesImported,
        ),
        isNotEmpty,
      );
    });

    test('a database failure keeps the captures for the next try', () async {
      await rules.addApp(wallet, 'Wallet');
      await controller.setEnabled(true);
      await controller.start();
      reader.post(capture('c-1'));
      await (await holder.get()).close();
      expect(await controller.importNow(), 0);
      expect(reader.waiting, hasLength(1), reason: 'nothing was lost');
    });

    test('a capture taken twice makes one draft', () async {
      await rules.addApp(wallet, 'Wallet');
      await controller.setEnabled(true);
      await controller.start();
      reader.post(capture('c-1'));
      // As if the app died after writing the drafts and before deleting.
      await drafts.addCaptured(
        draftsFromCaptures(
          [capture('c-1')],
          apps: controller.apps,
          masks: const [],
          currencyOfAccount: (_) => null,
          familyCurrency: 'EUR',
        ),
      );
      expect(await controller.importNow(), 0);
      expect(await drafts.loadAll(), hasLength(1));
      expect(reader.waiting, isEmpty);
    });

    test('switching off takes what waits first, then stops', () async {
      await rules.addApp(wallet, 'Wallet');
      await controller.setEnabled(true);
      await controller.start();
      reader.waiting.add(capture('c-1'));
      await controller.setEnabled(false);
      expect(await drafts.loadAll(), hasLength(1));
      expect(reader.enabled, isFalse);
      expect(reader.watched, isEmpty);
      expect(
        await settings.get(NotificationReaderController.settingKey),
        isNull,
      );
    });

    test('removing an app stops watching it', () async {
      await controller.setEnabled(true);
      await controller.start();
      await controller.addApp(
        const InstalledApp(package: wallet, label: 'Wallet'),
      );
      await controller.addApp(const InstalledApp(package: bank, label: 'Bank'));
      await pumpEventQueue();
      expect(reader.watched, unorderedEquals([wallet, bank]));
      await controller.removeApp(bank);
      await pumpEventQueue();
      expect(reader.watched, [wallet]);
    });

    test('dropped captures are counted in the log, nothing else', () async {
      reader.dropped = 3;
      await controller.start();
      final e = log.entries.firstWhere(
        (e) => e.event == LogEvent.notificationCapturesDropped,
      );
      expect(e.count, 3);
    });
  });
}

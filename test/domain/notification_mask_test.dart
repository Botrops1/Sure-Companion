import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/entry.dart';
import 'package:sure_companion/domain/notification_mask.dart';

NotificationMask mask({
  String? title,
  String? text,
  int position = 0,
  String id = 'm-1',
}) => NotificationMask(
  id: id,
  package: 'com.example.testwallet',
  position: position,
  type: EntryType.expense,
  titlePattern: title,
  textPattern: text,
);

void main() {
  group('notificationAmountCents', () {
    test('reads comma and point decimals', () {
      expect(notificationAmountCents('12,50', 'EUR'), 1250);
      expect(notificationAmountCents('12.50', 'EUR'), 1250);
      expect(notificationAmountCents('12,5', 'EUR'), 1250);
      expect(notificationAmountCents('12', 'EUR'), 1200);
    });

    test('reads thousands separators of every kind', () {
      expect(notificationAmountCents('1.234,56', 'EUR'), 123456);
      expect(notificationAmountCents('1,234.56', 'USD'), 123456);
      expect(notificationAmountCents('1 234,56', 'EUR'), 123456);
      expect(notificationAmountCents('1 234,56', 'EUR'), 123456);
      expect(notificationAmountCents("1'234.56", 'CHF'), 123456);
      expect(notificationAmountCents('1.234.567,89', 'EUR'), 123456789);
    });

    test('a single separator before three digits is a thousands one', () {
      expect(notificationAmountCents('1.234', 'EUR'), 123400);
      expect(notificationAmountCents('1,234', 'USD'), 123400);
    });

    test('follows the currency\'s decimals', () {
      expect(notificationAmountCents('1.234', 'JPY'), 1234);
      expect(notificationAmountCents('12,50', 'JPY'), isNull);
    });

    test('refuses zero, junk and huge numbers', () {
      expect(notificationAmountCents('0,00', 'EUR'), isNull);
      expect(notificationAmountCents('abc', 'EUR'), isNull);
      expect(notificationAmountCents('12345678901,00', 'EUR'), isNull);
    });
  });

  group('readWithMask', () {
    test('reads a wallet-style message: merchant in the title', () {
      final r = readWithMask(
        mask(title: '{merchant}', text: '{amount} with Visa *'),
        'Test Shop',
        '€12.50 with Visa •••• 1234',
      )!;
      expect(r.merchant, 'Test Shop');
      expect(r.amountText, '12.50');
      expect(r.currency, 'EUR');
      expect(notificationAmountCents(r.amountText!, r.currency!), 1250);
    });

    test('reads a bank-style message with the currency after the amount', () {
      final r = readWithMask(
        mask(text: 'Card payment {amount} at {merchant}'),
        'Test Bank',
        'Card payment 1.234,56 EUR at Test Bakery Ltd.',
      )!;
      expect(r.amountText, '1.234,56');
      expect(r.currency, 'EUR');
      expect(r.merchant, 'Test Bakery Ltd.');
    });

    test('ignores case and the number of spaces', () {
      final r = readWithMask(
        mask(text: 'card PAYMENT {amount}'),
        '',
        'Card   payment\n12,50 €',
      )!;
      expect(r.amountText, '12,50');
      expect(r.currency, 'EUR');
    });

    test('may match a part of the text', () {
      final r = readWithMask(
        mask(text: 'paid {amount}'),
        '',
        'Hello! You paid 3,20 zł today.',
      )!;
      expect(r.amountText, '3,20');
      expect(r.currency, 'PLN');
    });

    test('a merchant in the middle stops at the next literal', () {
      final r = readWithMask(
        mask(text: 'at {merchant} on *'),
        '',
        'Spent 5,00 € at Test Cafe on 18.11.',
      )!;
      expect(r.merchant, 'Test Cafe');
    });

    test('an amount without a currency has none', () {
      final r = readWithMask(mask(text: 'amount {amount}'), '', 'amount 7,99')!;
      expect(r.amountText, '7,99');
      expect(r.currency, isNull);
    });

    test('an ordinary word next to the amount is not a currency', () {
      final r = readWithMask(
        mask(text: '{amount}'),
        '',
        'Paid 4,10 for coffee',
      )!;
      expect(r.amountText, '4,10');
      expect(r.currency, isNull);
    });

    test('every set pattern must match', () {
      final m = mask(title: 'Test Bank', text: 'payment {amount}');
      expect(readWithMask(m, 'Other', 'payment 1,00 €'), isNull);
      expect(readWithMask(m, 'Test Bank', 'login code 1234'), isNull);
      expect(readWithMask(m, 'Test Bank', 'payment 1,00 €'), isNotNull);
    });

    test('regex characters in a pattern are plain text', () {
      final r = readWithMask(
        mask(text: 'Paid (card) {amount}?'),
        '',
        'Paid (card) 2,00 €?',
      );
      expect(r, isNotNull);
      expect(readWithMask(mask(text: 'Paid (card)'), '', 'Paid card'), isNull);
    });

    test('a mask with a broken pattern never matches', () {
      expect(readWithMask(mask(text: '{price}'), '', '{price}'), isNull);
      expect(readWithMask(mask(), 'a', 'b'), isNull);
    });
  });

  group('readNotification', () {
    test('tries the masks in their order, first match wins', () {
      final masks = [
        mask(id: 'second', position: 1, text: '{amount}'),
        mask(id: 'first', position: 0, text: 'refund {amount}'),
      ];
      expect(readNotification(masks, '', 'refund 2,00 €')!.mask.id, 'first');
      expect(readNotification(masks, '', 'paid 2,00 €')!.mask.id, 'second');
      expect(readNotification(masks, '', 'no number here'), isNull);
    });
  });

  group('checkMaskPatterns', () {
    test('needs one pattern and known placeholders once', () {
      expect(checkMaskPatterns(null, ' '), MaskProblem.empty);
      expect(checkMaskPatterns('{amount}', '{amount}'), MaskProblem.twoAmounts);
      expect(
        checkMaskPatterns('{merchant}', 'at {merchant}'),
        MaskProblem.twoMerchants,
      );
      expect(
        checkMaskPatterns(null, '{price}'),
        MaskProblem.unknownPlaceholder,
      );
      expect(checkMaskPatterns('{merchant}', '{AMOUNT} *'), isNull);
    });
  });
}

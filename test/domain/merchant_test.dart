import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/merchant.dart';

void main() {
  test('a typed merchant name is cleaned for the server', () {
    expect(cleanMerchantName('  Test   Shop \n'), 'Test Shop');
    expect(cleanMerchantName('   '), isNull);
    expect(cleanMerchantName('x' * 150)!.length, 100);
    expect(cleanMerchantName('Bäckerei "Zum Eck"'), 'Bäckerei "Zum Eck"');
  });

  test('a typed name that already exists is found, whatever its case', () {
    const shop = EntryMerchant(id: 'm1', name: 'Test Shop');
    final gone = EntryMerchant(
      id: 'm2',
      name: 'Old Shop',
      goneOnServerAt: DateTime.utc(2026, 11, 1),
    );
    expect(merchantNamed([shop, gone], ' test shop ')?.id, 'm1');
    expect(merchantNamed([shop, gone], 'Old Shop'), isNull, reason: 'gone');
    expect(merchantNamed([shop], 'Other'), isNull);
    expect(merchantNamed([shop], ''), isNull);
  });
}

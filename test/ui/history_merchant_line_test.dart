// Issue #59: the merchant goes to the small line only when the big line is a note.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/ui/history_screen.dart';

void main() {
  test('a note in the big line: the merchant moves to the small line', () {
    expect(
      historyMerchantLine(entryName: 'Birthday gift', merchantName: 'Amazon'),
      'Amazon',
    );
  });

  test('no note: the name already is the merchant, nothing repeated', () {
    expect(
      historyMerchantLine(entryName: 'Amazon', merchantName: 'amazon '),
      isNull,
    );
  });

  test('no merchant: nothing to add', () {
    expect(historyMerchantLine(entryName: 'Lunch', merchantName: null), isNull);
    expect(historyMerchantLine(entryName: 'Lunch', merchantName: '  '), isNull);
  });
}

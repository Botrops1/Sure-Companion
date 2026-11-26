// Issue #60: a merchant read from a notification finds look-alikes.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/merchant.dart';
import 'package:sure_companion/domain/merchant_match.dart';

EntryMerchant m(String name, {bool gone = false}) => EntryMerchant(
  id: name,
  name: name,
  goneOnServerAt: gone ? DateTime.utc(2026, 11, 1) : null,
);

List<String> names(List<MerchantMatch> found) => [
  for (final f in found) f.merchant.name,
];

void main() {
  final merchants = [
    m('Amazon'),
    m('Amazon Prime Video'),
    m('Amazon Web Services'),
    m('Starbucks'),
    m('Bäckerei Müller'),
    m('Test Wallet Shop'),
    m('Rewe'),
    m('Old Shop', gone: true),
  ];

  test('"Amazon Europe" proposes "Amazon" first, then the longer ones', () {
    final found = similarMerchants(merchants, 'Amazon Europe');
    expect(names(found).first, 'Amazon');
    expect(found.first.score, 90);
    expect(
      names(found),
      containsAll(['Amazon Prime Video', 'Amazon Web Services']),
    );
  });

  test('an exact name scores 100, ignoring case, accents and punctuation', () {
    expect(similarMerchants(merchants, 'BACKEREI MULLER').first.score, 100);
    expect(similarMerchants(merchants, 'amazon.').first.score, 100);
  });

  test('a company suffix and a country do not matter', () {
    expect(names(similarMerchants(merchants, 'Starbucks GmbH')), ['Starbucks']);
    expect(names(similarMerchants(merchants, 'REWE DE')), ['Rewe']);
  });

  test('a prefix and a small typo are found, a stranger is not', () {
    expect(names(similarMerchants(merchants, 'Starbu')), ['Starbucks']);
    expect(names(similarMerchants(merchants, 'Starbuks')), ['Starbucks']);
    expect(similarMerchants(merchants, 'Lidl'), isEmpty);
    expect(similarMerchants(merchants, 'Re'), isEmpty);
  });

  test('a merchant the server dropped is never offered', () {
    expect(similarMerchants(merchants, 'Old Shop'), isEmpty);
  });

  test('empty or only-noise names give nothing wrong', () {
    expect(similarMerchants(merchants, '   '), isEmpty);
    expect(similarMerchants(merchants, 'GmbH'), isEmpty);
  });

  test('at most four, closest first', () {
    final many = [for (var i = 0; i < 8; i++) m('Amazon Extra $i')];
    final found = similarMerchants([...many, m('Amazon')], 'Amazon Europe');
    expect(found, hasLength(4));
    expect(found.first.merchant.name, 'Amazon');
    expect([
      for (var i = 1; i < found.length; i++)
        found[i - 1].score >= found[i].score,
    ], everyElement(isTrue));
  });
}

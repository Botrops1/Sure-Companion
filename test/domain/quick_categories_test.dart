import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/category.dart';
import 'package:sure_companion/domain/quick_categories.dart';

void main() {
  group('mostUsedCategories (issue #36)', () {
    const food = EntryCategory(id: 'f', name: 'Food');
    const fun = EntryCategory(id: 'u', name: 'Fun');
    const bus = EntryCategory(id: 'b', name: 'Bus');
    final gone = EntryCategory(
      id: 'g',
      name: 'Gone',
      goneOnServerAt: DateTime(2026),
    );

    test('most used first, ties by name; unused and gone ones left out', () {
      final list = mostUsedCategories(
        [food, fun, bus, gone, const EntryCategory(id: 'z', name: 'Zero')],
        {'f': 3, 'u': 3, 'b': 9, 'g': 50, 'z': 0},
      );
      expect(list.map((c) => c.id), ['b', 'f', 'u']);
    });

    test('nothing used: nothing to show', () {
      expect(mostUsedCategories([food], {}), isEmpty);
    });
  });

  group('chipsThatFit', () {
    int fit(List<double> w, {int lines = 2}) =>
        chipsThatFit(w, available: 100, spacing: 10, maxLines: lines);

    test('all fit in one line', () => expect(fit([40, 40]), 2));
    test('wraps to a second line', () => expect(fit([60, 60, 60]), 2));
    test('stops when the second line is full', () {
      // Each 60-wide chip needs a line of its own: two lines, two chips.
      expect(fit([60, 60, 60, 60]), 2);
    });
    test('a chip wider than the line counts as a full line', () {
      expect(fit([500, 500, 500]), 2);
    });
    test('one line only', () => expect(fit([60, 60], lines: 1), 1));
    test('empty', () => expect(fit([]), 0));
  });
}

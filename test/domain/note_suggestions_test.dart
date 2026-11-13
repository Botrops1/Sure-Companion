// M6 step 4: "Bäc" in the note shows up to 3 earlier notes.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/note_suggestions.dart';

NoteCandidate note(String text, int uses, [int day = 1]) =>
    NoteCandidate(text, uses, DateTime.utc(2026, 11, day));

void main() {
  final notes = [
    note('Bäckerei Müller', 4),
    note('Bäckerei Schmidt', 9),
    note('Bäcker am Eck', 1, 10),
    note('Brot vom Bäcker', 2),
    note('Bäcksteinweg', 1, 2),
    note('Tankstelle', 7),
  ];

  test('nothing before three letters', () {
    expect(suggestNotes(notes, 'Bä'), isEmpty);
    expect(suggestNotes(notes, ' Bä '), isEmpty);
    expect(suggestNotes(notes, ''), isEmpty);
  });

  test('"Bäc" finds up to three, the most used first', () {
    expect(suggestNotes(notes, 'Bäc'), [
      'Bäckerei Schmidt',
      'Bäckerei Müller',
      'Bäcker am Eck', // 1 use, but newer than Bäcksteinweg
    ]);
  });

  test('case is ignored, also for umlauts', () {
    expect(suggestNotes(notes, 'BÄC').first, 'Bäckerei Schmidt');
    expect(suggestNotes(notes, 'tank'), ['Tankstelle']);
  });

  test('a note that starts with the text comes before one with a matching '
      'later word', () {
    final result = suggestNotes(notes, 'Bäcker');
    expect(result.take(3), [
      'Bäckerei Schmidt',
      'Bäckerei Müller',
      'Bäcker am Eck',
    ]);
    expect(result.contains('Brot vom Bäcker'), isFalse, reason: 'limit of 3');
    expect(suggestNotes([note('Brot vom Bäcker', 2)], 'Bäcker'), [
      'Brot vom Bäcker',
    ]);
  });

  test('a note equal to what is typed is not offered', () {
    expect(suggestNotes([note('Tankstelle', 3)], 'tankstelle'), isEmpty);
  });

  test('the limit can be changed', () {
    expect(suggestNotes(notes, 'Bäc', limit: 1), ['Bäckerei Schmidt']);
  });

  group('isRememberableNote', () {
    test('only a note the user wrote counts', () {
      expect(isRememberableNote('Bread'), isTrue);
      expect(isRememberableNote('  '), isFalse);
      expect(isRememberableNote('Food', categoryName: 'food'), isFalse);
      expect(isRememberableNote('Bakery', merchantName: ' Bakery '), isFalse);
      expect(
        isRememberableNote(
          'Bread',
          categoryName: 'Food',
          merchantName: 'Bakery',
        ),
        isTrue,
      );
    });
  });
}

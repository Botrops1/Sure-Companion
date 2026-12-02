// The owner's rules for the rows of a split (numbered as in the request):
// 2-4 the first row has "+", the others "X"; 5 "X" removes a row; 6 one row
// left means no split; 7 "+" adds a row at the bottom; 8 the rows must add up
// to the total; 9 the last row fills itself in, but may be edited.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/split_lines.dart';
import 'package:sure_companion/ui/split_editor.dart';

void main() {
  late int? total;
  late int changes;
  late SplitEditor editor;

  String format(int cents) {
    final whole = cents ~/ 100;
    final fraction = (cents % 100).toString().padLeft(2, '0');
    return '$whole,$fraction';
  }

  SplitEditor make({String? firstChoice = 'c-1'}) => SplitEditor(
    onChanged: () => changes++,
    totalCents: () => total,
    currency: () => 'EUR',
    formatCents: format,
    firstChoice: firstChoice,
  );

  setUp(() {
    total = 5050;
    changes = 0;
    editor = make();
  });
  tearDown(() => editor.dispose());

  void type(int row, String text) => editor.rows[row].amount.text = text;
  String text(int row) => editor.rows[row].amount.text;

  group('starting', () {
    test('two rows; the first keeps the category that was chosen', () {
      expect(editor.rows, hasLength(2));
      expect(editor.rows[0].choiceId, 'c-1');
      expect(editor.rows[1].choiceId, isNull);
      expect(editor.rows.every((r) => r.amount.text.isEmpty), isTrue);
    });
  });

  group('rule 9: the last row fills itself in', () {
    test('two rows: after the first amount, the second is the rest', () {
      type(0, '30,00');
      expect(text(1), '20,50');
    });

    test('three rows: after the second amount, the third is the rest', () {
      editor.add();
      type(0, '10,00');
      expect(text(2), '', reason: 'the second row is still empty');
      type(1, '20,00');
      expect(text(2), '20,50');
    });

    test('it follows changes of the other amounts', () {
      type(0, '30,00');
      type(0, '25,00');
      expect(text(1), '25,50');
    });

    test('it follows the total', () {
      type(0, '30,00');
      total = 6000;
      editor.recompute();
      expect(text(1), '30,00');
    });

    test('it is emptied again when nothing is left', () {
      type(0, '30,00');
      expect(text(1), '20,50');
      type(0, '50,50');
      expect(text(1), '');
      type(0, '60,00');
      expect(text(1), '');
    });

    test('manual edits are allowed and then kept', () {
      editor.rows[1].choiceId = 'c-2';
      type(0, '30,00');
      type(1, '15,00'); // the user overrides the suggestion
      type(0, '25,00');
      expect(text(1), '15,00', reason: 'typed by the user, so it stays');
      // The balance then says what is still missing.
      expect(editor.balance().left, 1050);
      expect(editor.problem(), SplitProblem.sumMismatch);
    });

    test('clearing the last row hands it back to the form', () {
      type(0, '30,00');
      type(1, '15,00');
      type(1, '');
      expect(text(1), '20,50');
    });

    test('nothing is filled in without a valid total', () {
      total = null;
      type(0, '30,00');
      expect(text(1), '');
    });
  });

  group('rule 7: "+" adds a row at the bottom', () {
    test('a new empty row at the end', () {
      editor.add();
      expect(editor.rows, hasLength(3));
      expect(editor.rows.last.choiceId, isNull);
      expect(changes, greaterThan(0));
    });

    test(
      'a last row that the form had filled in is emptied for the new one',
      () {
        type(0, '30,00');
        expect(text(1), '20,50');
        editor.add();
        expect(text(1), '', reason: 'it was only a suggestion');
        expect(text(2), '');
        type(1, '15,00');
        expect(text(2), '5,50');
      },
    );

    test('an amount the user typed in the last row stays', () {
      type(0, '30,00');
      type(1, '15,00');
      editor.add();
      expect(text(1), '15,00');
      expect(text(2), '5,50');
    });

    test('there is a limit', () {
      while (editor.canAdd) {
        editor.add();
      }
      expect(editor.rows, hasLength(SplitEditor.maxRows));
      editor.add();
      expect(editor.rows, hasLength(SplitEditor.maxRows));
    });
  });

  group('rules 5 and 6: "X" removes a row', () {
    test('three rows: a row goes, the split stays', () {
      editor.add();
      expect(editor.remove(1), isFalse);
      expect(editor.rows, hasLength(2));
    });

    test('two rows: one row left is no split any more', () {
      editor.rows[0].choiceId = 'c-7';
      expect(editor.remove(1), isTrue);
      expect(editor.rows, hasLength(1));
      // The form takes this category over as the plain category field.
      expect(editor.firstChoice, 'c-7');
    });

    test('removing the first row keeps the second as the first', () {
      editor.rows[1].choiceId = 'c-2';
      expect(editor.remove(0), isTrue);
      expect(editor.firstChoice, 'c-2');
    });

    test('removing the last of three: the new last row takes the rest', () {
      editor.add();
      type(0, '10,00');
      type(1, '20,00');
      expect(text(2), '20,50');
      editor.remove(2);
      expect(editor.rows, hasLength(2));
      expect(text(1), '40,50');
    });

    test('removing a middle row: the last row follows', () {
      editor.add();
      type(0, '10,00');
      type(1, '20,00');
      editor.remove(1);
      expect(text(1), '40,50');
    });
  });

  group('rule 8: the check before saving', () {
    void ready() {
      editor.rows[0].choiceId = 'c-1';
      editor.rows[1].choiceId = 'c-2';
    }

    test('rows that add up to the total are accepted, with their lines', () {
      ready();
      type(0, '30,00');
      expect(text(1), '20,50');
      expect(editor.problem(), isNull);
      final lines = editor.lines()!;
      expect(lines.map((l) => (l.categoryId, l.cents)), [
        ('c-1', 3000),
        ('c-2', 2050),
      ]);
    });

    test('a sum that is a cent off is refused', () {
      ready();
      type(0, '30,00');
      type(1, '20,49');
      expect(editor.problem(), SplitProblem.sumMismatch);
      expect(editor.lines(), isNull);
    });

    test('too much is refused too', () {
      ready();
      type(0, '30,00');
      type(1, '20,51');
      expect(editor.problem(), SplitProblem.sumMismatch);
    });

    test('a row without an amount, without a category, or no total', () {
      ready();
      expect(editor.problem(), SplitProblem.needAmounts);
      type(0, '30,00');
      editor.rows[1].choiceId = null;
      expect(editor.problem(), SplitProblem.needChoices);
      editor.rows[1].choiceId = 'c-2';
      total = null;
      expect(editor.problem(), SplitProblem.needTotal);
    });

    test(
      'an amount that is not a number or has too many decimals is no amount',
      () {
        ready();
        type(0, '30,001');
        expect(editor.balance().amounts[0], isNull);
        type(0, 'abc');
        expect(editor.problem(), SplitProblem.needAmounts);
      },
    );

    test('a dot or a comma both work', () {
      ready();
      type(0, '30.00');
      expect(editor.balance().amounts[0], 3000);
    });
  });

  group('editing a split that was saved before', () {
    test('the rows come back as typed amounts', () {
      final back = SplitEditor.fromLines(
        const [
          SplitLine(categoryId: 'c-1', cents: 3000),
          SplitLine(categoryId: 'c-2', cents: 2050),
        ],
        onChanged: () {},
        totalCents: () => 5050,
        currency: () => 'EUR',
        formatCents: format,
      );
      expect(back.rows.map((r) => r.amount.text), ['30,00', '20,50']);
      expect(back.rows.map((r) => r.choiceId), ['c-1', 'c-2']);
      expect(back.problem(), isNull);
      // The last row counts as typed: it is not overwritten when the total is
      // edited.
      expect(back.rows.last.manual, isTrue);
      back.dispose();
    });
  });

  group('issue #69: a draft split by account', () {
    SplitEditor fromParts(List<(String?, int?)> parts) => SplitEditor.fromParts(
      parts,
      onChanged: () {},
      totalCents: () => total,
      currency: () => 'EUR',
      formatCents: format,
    );

    test('rows come back with what was kept; an empty last row is filled in '
        'again', () {
      total = 1000;
      final back = fromParts(const [('a1', 700), ('a2', null)]);
      expect(back.rows.map((r) => r.choiceId), ['a1', 'a2']);
      expect(back.rows.map((r) => r.amount.text), ['7,00', '3,00']);
      expect(back.rows.last.manual, isFalse);
      back.dispose();
    });

    test('a single kept part still gives two rows', () {
      final back = fromParts(const [('a1', null)]);
      expect(back.rows, hasLength(2));
      back.dispose();
    });

    test('the draft keeps each row, also when they do not add up', () {
      total = 1000;
      editor.rows[0].choiceId = 'a1';
      type(0, '6');
      editor.rows.last.manual = true;
      type(1, '3');
      editor.rows[1].choiceId = 'a3';
      expect(editor.problem(), SplitProblem.sumMismatch);
      expect(editor.parts(), isNull, reason: 'cannot be sent');
      expect(editor.draftParts(), [('a1', 600), ('a3', 300)]);
    });

    test('a draft does not keep the amount the form filled into the last '
        'row: reopened, that row follows the total again', () {
      total = 3000;
      editor.rows[0].choiceId = 'a1';
      editor.rows[1].choiceId = 'a2';
      type(0, '10');
      expect(text(1), '20,00', reason: 'filled in by the form');
      final kept = editor.draftParts();
      expect(kept, [('a1', 1000), ('a2', null)]);
      final back = fromParts(kept);
      expect(back.rows.map((r) => r.amount.text), ['10,00', '20,00']);
      total = 4000;
      back.recompute();
      expect(back.rows.last.amount.text, '30,00');
      expect(back.problem(), isNull);
      back.dispose();
    });

    test('a last row the user typed is kept by the draft', () {
      total = 3000;
      type(0, '10');
      type(1, '5');
      expect(editor.draftParts().last.$2, 500);
    });

    test('clearChoices: a refused choice and a repeated one ask again', () {
      final three = fromParts(const [('a1', null), ('a2', null), ('a1', null)]);
      expect(three.clearChoices((i, id) => id != 'a2'), isTrue);
      expect(three.rows.map((r) => r.choiceId), ['a1', null, null]);
      expect(three.problem(), isNot(isNull));
      expect(three.clearChoices((i, id) => true), isFalse);
      three.dispose();
    });

    test('clearAmountsInvalidIn: amounts that do not fit the new currency '
        'are emptied, the last row is filled in again', () {
      total = 3000;
      type(0, '12,50');
      type(1, '');
      editor.clearAmountsInvalidIn('JPY');
      expect(text(0), '', reason: '12,50 yen is not an amount');
      type(0, '10');
      expect(text(1), '20,00', reason: 'the last row follows again');
    });

    test('an amount that is not valid is found (an empty one is fine)', () {
      type(0, '');
      expect(editor.hasInvalidAmount, isFalse);
      type(0, '1,234');
      expect(editor.hasInvalidAmount, isTrue);
    });
  });
}

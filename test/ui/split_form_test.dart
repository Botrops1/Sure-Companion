// The split part of the entry form, on the real screen (with a fake server, not
// the real one). The numbers are the owner's rules for the form.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/draft.dart';

import '../support/entry_steps.dart';

Finder splitButton() => find.byKey(const ValueKey('split-button'));
Finder amountOf(int row) => find.byKey(ValueKey('split-amount-$row'));
Finder categoryOf(int row) => find.byKey(ValueKey('split-category-$row'));
Finder addRow() => find.byKey(const ValueKey('split-add'));
Finder removeRow(int row) => find.byKey(ValueKey('split-remove-$row'));
Finder foodChip() => find.widgetWithText(ChoiceChip, 'Food');

Future<void> typeIn(WidgetTester tester, Finder field, String text) async {
  await tester.enterText(field, text);
  await tester.pump();
}

String fieldText(WidgetTester tester, Finder field) =>
    tester.widget<TextField>(field).controller!.text;

/// Opens the category picker of split row [row] and chooses [label].
Future<void> chooseRowCategory(
  WidgetTester tester,
  int row,
  String label,
) async {
  await tester.tap(categoryOf(row));
  await tester.pumpAndSettle();
  await tester.tap(find.text(label));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('rules 1-4: the split button swaps the chips and the category '
      'field for the rows', (tester) async {
    await startedApp(tester);
    // One earlier entry in Food makes "Food" a quick chip.
    await openForm(tester);
    await typeAmount(tester, '3');
    await pickCategory(tester, 'Food');
    await save(tester);
    await tester.pumpAndSettle();
    await openForm(tester);
    await typeAmount(tester, '50,50');

    // Before: a small split button next to the category field, and the chips.
    expect(splitButton(), findsOneWidget);
    expect(foodChip(), findsOneWidget);
    expect(find.text('Choose a category'), findsOneWidget);
    expect(addRow(), findsNothing);

    await tester.tap(splitButton());
    await tester.pumpAndSettle();

    // 1. the chips are gone. 2. the split button became "+". 3. row 1 has an
    // amount field and a category drop-down. 4. a second row has an "X".
    expect(foodChip(), findsNothing);
    expect(splitButton(), findsNothing);
    expect(find.text('Choose a category'), findsNothing);
    expect(addRow(), findsOneWidget);
    expect(amountOf(0), findsOneWidget);
    expect(categoryOf(0), findsOneWidget);
    expect(removeRow(1), findsOneWidget);
    expect(amountOf(1), findsOneWidget);
    expect(categoryOf(1), findsOneWidget);
    expect(removeRow(0), findsNothing, reason: 'the first row has "+", not X');
    await finish(tester);
  });

  testWidgets('rule 9: the second amount fills itself in, and may be changed', (
    tester,
  ) async {
    await startedApp(tester);
    await openForm(tester);
    await typeAmount(tester, '50,50');
    await tester.tap(splitButton());
    await tester.pumpAndSettle();

    await typeIn(tester, amountOf(0), '30');
    expect(fieldText(tester, amountOf(1)), '20,50');
    // The total changes: the last row follows.
    await typeAmount(tester, '60');
    expect(fieldText(tester, amountOf(1)), '30,00');
    // The user overrides the last row: it is kept.
    await typeIn(tester, amountOf(1), '10');
    await typeIn(tester, amountOf(0), '40');
    expect(fieldText(tester, amountOf(1)), '10');
    expect(find.text('10,00$nbsp€ still to assign'), findsOneWidget);
    await finish(tester);
  });

  testWidgets('rules 5-7: "+" adds a row at the bottom, "X" takes one away, '
      'one row left goes back to the plain form', (tester) async {
    await startedApp(tester);
    await openForm(tester);
    await typeAmount(tester, '50,50');
    await pickCategory(tester, 'Food');
    await tester.tap(splitButton());
    await tester.pumpAndSettle();

    // 7. "+" adds one more row at the bottom.
    await tester.tap(addRow());
    await tester.pumpAndSettle();
    expect(amountOf(2), findsOneWidget);
    expect(removeRow(2), findsOneWidget);

    // 5. "X" deletes a row.
    await tester.tap(removeRow(2));
    await tester.pumpAndSettle();
    expect(amountOf(2), findsNothing);
    expect(amountOf(1), findsOneWidget);

    // 6. With one row left the plain form is back, keeping the category.
    await tester.tap(removeRow(1));
    await tester.pumpAndSettle();
    expect(amountOf(0), findsNothing);
    expect(splitButton(), findsOneWidget);
    expect(find.text('Food'), findsWidgets);
    expect(find.text('Choose a category'), findsNothing);
    await finish(tester);
  });

  testWidgets('rule 8: a sum that does not match the total is not saved, and '
      'says by how much', (tester) async {
    final h = await startedApp(tester);
    await openForm(tester);
    await typeAmount(tester, '50,50');
    await pickCategory(tester, 'Food');
    await tester.tap(splitButton());
    await tester.pumpAndSettle();
    await chooseRowCategory(tester, 1, 'Salary');
    await typeIn(tester, amountOf(0), '30');
    await typeIn(tester, amountOf(1), '20,49'); // one cent short

    await scrollTo(tester, find.text('Save'));
    await scrollIntoReach(tester, find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'The parts add up to 50,49$nbsp€, but the total is 50,50$nbsp€.',
      ),
      findsOneWidget,
    );
    // Nothing was saved, and the form is still open.
    expect(await h.env.entries.loadPending(), isEmpty);
    expect(amountOf(0), findsOneWidget);
    await finish(tester);
  });

  testWidgets(
    'a split is saved to the phone first, then sent as the entry plus '
    'its split',
    (tester) async {
      final h = await startedApp(tester);
      await openForm(tester);
      await typeAmount(tester, '50,50');
      await pickCategory(tester, 'Food');
      await tester.tap(splitButton());
      await tester.pumpAndSettle();
      await chooseRowCategory(tester, 1, 'Salary');
      await typeIn(tester, amountOf(0), '30');
      expect(fieldText(tester, amountOf(1)), '20,50');

      await save(tester);
      await finish(tester);

      final entries = await h.env.entries.loadPending();
      // Sent already (the fake server is online), so nothing waits any more.
      expect(entries, isEmpty);
      expect(h.sure.createdBodies.single['amount'], '50.50');
      final parts = h.sure.splitBodies.single['splits'] as List;
      expect(parts.map((p) => p['amount']), ['30.00', '20.50']);
      expect(parts.map((p) => p['category_id']), ['c-food', 'c-pay']);
    },
  );

  testWidgets('the owner can see the parts in the history', (tester) async {
    await startedApp(tester);
    await openForm(tester);
    await typeAmount(tester, '50,50');
    await pickCategory(tester, 'Food');
    await tester.tap(splitButton());
    await tester.pumpAndSettle();
    await chooseRowCategory(tester, 1, 'Salary');
    await typeIn(tester, amountOf(0), '30');
    await save(tester);
    await finish(tester);

    await openHistoryFromHome(tester);
    expect(
      find.textContaining('Food 30,00$nbsp€ + Salary 20,50$nbsp€'),
      findsOneWidget,
    );
    await finish(tester);
  });

  testWidgets('an entry that waits to be sent opens with its rows, and a '
      'change to them is what goes up', (tester) async {
    final h = await startedApp(tester, offlineAtStart: true);
    await openForm(tester);
    await typeAmount(tester, '50,50');
    await pickCategory(tester, 'Food');
    await tester.tap(splitButton());
    await tester.pumpAndSettle();
    await chooseRowCategory(tester, 1, 'Salary');
    await typeIn(tester, amountOf(0), '30');
    await save(tester);
    await finish(tester);
    expect(h.sure.createdBodies, isEmpty, reason: 'offline');

    await openHistoryFromHome(tester);
    await tester.tap(find.textContaining('Food + Salary').first);
    await tester.pumpAndSettle();

    // The rows are there, as they were saved.
    expect(fieldText(tester, amountOf(0)), '30,00');
    expect(fieldText(tester, amountOf(1)), '20,50');
    expect(splitButton(), findsNothing);

    // Change the first part: the second follows only if the user had not typed
    // there, so both are set by hand here.
    await typeIn(tester, amountOf(0), '25');
    await typeIn(tester, amountOf(1), '25,50');
    await save(tester);
    await finish(tester);

    h.sure.upHosts.add('sure.example.ts.net');
    await h.controller.checkConnection(force: true);
    await h.sync.syncNow();
    await tester.pumpAndSettle();
    final parts = h.sure.splitBodies.single['splits'] as List;
    expect(parts.map((p) => p['amount']), ['25.00', '25.50']);
    await finish(tester);
  });

  testWidgets('issue #69: a split by category can be kept as a draft, also '
      'when the parts do not add up, and comes back when the draft is opened', (
    tester,
  ) async {
    final h = await startedApp(tester);
    await openForm(tester);
    await typeAmount(tester, '50,50');
    await tester.tap(splitButton());
    await tester.pumpAndSettle();
    await typeIn(tester, amountOf(0), '20');
    await typeIn(tester, amountOf(1), '10');
    await chooseRowCategory(tester, 0, 'Food');
    await chooseRowCategory(tester, 1, 'Salary');
    expect(find.textContaining('still to assign'), findsOneWidget);

    // Save sends nothing while the parts do not add up...
    await save(tester);
    expect(h.sure.createdBodies, isEmpty);
    expect(find.text('Save'), findsOneWidget, reason: 'still on the form');

    // ...but the draft button is there and keeps the rows.
    final draft = find.widgetWithText(TextButton, 'Save as draft');
    await scrollTo(tester, draft);
    await scrollIntoReach(tester, draft);
    await tester.tap(draft);
    await tester.pumpAndSettle();
    final kept = (await h.env.drafts.loadAll()).single.content;
    expect(kept.amountCents, 5050);
    expect(kept.categoryId, 'c-food', reason: 'the first part\'s category');
    expect(kept.categorySplit, const [
      DraftSplitPart(id: 'c-food', amountCents: 2000, currency: 'EUR'),
      DraftSplitPart(id: 'c-pay', amountCents: 1000, currency: 'EUR'),
    ]);
    expect(h.sure.createdBodies, isEmpty, reason: 'a draft is never sent');

    // Opened again (listed by its categories): the rows are back; fixing the
    // last amount lets it be sent.
    await tester.tap(find.text('Food + Salary'));
    await tester.pumpAndSettle();
    expect(fieldText(tester, amountOf(0)), '20,00');
    expect(fieldText(tester, amountOf(1)), '10,00');
    await typeIn(tester, amountOf(1), '30,50');
    expect(find.text('The parts add up to the total.'), findsOneWidget);
    await save(tester);
    await tester.pumpAndSettle();
    expect(await h.env.drafts.loadAll(), isEmpty);
    final parts = h.sure.splitBodies.single['splits'] as List;
    expect(parts.map((p) => p['amount']), ['20.00', '30.50']);
    await finish(tester);
  });

  testWidgets('a part that is not a valid amount keeps the draft from being '
      'saved', (tester) async {
    final h = await startedApp(tester);
    await openForm(tester);
    await typeAmount(tester, '50,50');
    await tester.tap(splitButton());
    await tester.pumpAndSettle();
    await typeIn(tester, amountOf(0), '1,234');
    final draft = find.widgetWithText(TextButton, 'Save as draft');
    await scrollTo(tester, draft);
    await scrollIntoReach(tester, draft);
    await tester.tap(draft);
    await tester.pumpAndSettle();
    expect(await h.env.drafts.loadAll(), isEmpty);
    expect(find.text('Save'), findsOneWidget, reason: 'still on the form');
    await finish(tester);
  });

  testWidgets('a transfer has no split button', (tester) async {
    await startedApp(tester);
    await openForm(tester);
    expect(splitButton(), findsOneWidget);
    await tester.tap(find.text('Transfer'));
    await tester.pumpAndSettle();
    expect(splitButton(), findsNothing);
    await finish(tester);
  });
}

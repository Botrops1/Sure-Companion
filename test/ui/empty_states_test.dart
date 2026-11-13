// M9: empty states. Each list that can have nothing in it says so in plain
// words and says what to do, also on a small phone with the largest text.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/entry_steps.dart';
import '../support/fake_sure.dart';
import '../support/memory_secret_store.dart';

const phone = Size(360, 640);

void main() {
  testWidgets('a fresh install that has never been online: home explains', (
    tester,
  ) async {
    final harness = AppHarness(
      sure: FakeSure(), // nothing reachable
      store: MemorySecretStore(setUpStorage()),
    );
    await harness.start(tester, size: phone, textScale: 2);
    expect(tester.takeException(), isNull);

    expect(find.text('Offline'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('No accounts downloaded yet'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.textContaining('Pull down to try again'), findsOneWidget);
    harness.sync.appPaused();
  });

  testWidgets('no merchants yet: the picker says how to add one', (
    tester,
  ) async {
    final harness = await startedApp(tester, size: phone, textScale: 2);
    await openForm(tester);
    await scrollTo(tester, find.text('Choose a merchant'));
    await tester.ensureVisible(find.text('Choose a merchant'));
    await tester.tap(find.text('Choose a merchant'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(
      find.text('There are no merchants yet. Type a name to add one.'),
      findsOneWidget,
    );
    harness.sync.appPaused();
    await finish(tester);
  });

  testWidgets('no tags yet: the picker says where to create them', (
    tester,
  ) async {
    final harness = await startedApp(tester, size: phone, textScale: 2);
    await openForm(tester);
    await scrollTo(tester, find.text('Choose tags'));
    await tester.ensureVisible(find.text('Choose tags'));
    await tester.tap(find.text('Choose tags'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.textContaining('There are no tags yet'), findsOneWidget);
    harness.sync.appPaused();
    await finish(tester);
  });

  testWidgets('history with nothing in it', (tester) async {
    final harness = await startedApp(tester, size: phone, textScale: 2);
    await scrollTo(tester, find.text('History'));
    await tester.ensureVisible(find.text('History'));
    await tester.tap(find.text('History'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('No entries in this period'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    harness.sync.appPaused();
  });
}

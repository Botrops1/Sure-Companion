import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/app_harness.dart';
import '../support/memory_secret_store.dart';

void main() {
  testWidgets('starts in dark mode', (tester) async {
    await AppHarness().start(tester);

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.byType(Scaffold).first)).brightness,
      Brightness.dark,
    );
  });

  testWidgets('Settings opens the About screen', (tester) async {
    final harness = AppHarness(store: MemorySecretStore(setUpStorage()));
    await harness.start(tester);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    // The list is long: scroll to the last row first.
    await tester.scrollUntilVisible(find.text('About'), 200);
    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();

    expect(find.text('About'), findsOneWidget);
    expect(find.text('0.1.0 (build 7)'), findsOneWidget);
  });
}

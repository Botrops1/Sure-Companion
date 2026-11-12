import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/app/app.dart';
import 'package:sure_companion/app/app_info.dart';

void main() {
  const info = AppInfo(version: '0.1.0', buildNumber: '7', buildTime: null);

  testWidgets('starts in dark mode and shows the app name', (tester) async {
    await tester.pumpWidget(SureCompanionApp(appInfo: Future.value(info)));
    await tester.pumpAndSettle();

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app.themeMode, ThemeMode.dark);
    expect(
      Theme.of(tester.element(find.byType(Scaffold))).brightness,
      Brightness.dark,
    );
    expect(find.text('Sure Companion'), findsOneWidget);
  });

  testWidgets('the info button opens the About screen', (tester) async {
    await tester.pumpWidget(SureCompanionApp(appInfo: Future.value(info)));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('About this app'));
    await tester.pumpAndSettle();

    expect(find.text('About'), findsOneWidget);
    expect(find.text('0.1.0 (build 7)'), findsOneWidget);
  });
}

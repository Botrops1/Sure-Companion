import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/app/app_info.dart';
import 'package:sure_companion/l10n/app_localizations.dart';
import 'package:sure_companion/ui/about_screen.dart';

Widget _wrap(AppInfo info) => MaterialApp(
  localizationsDelegates: const [
    AppLocalizations.delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ],
  supportedLocales: AppLocalizations.supportedLocales,
  home: AboutScreen(appInfo: Future.value(info)),
);

void main() {
  testWidgets(
    'shows name, version, build time, unofficial note, licence, source',
    (tester) async {
      await tester.pumpWidget(
        _wrap(
          const AppInfo(
            version: '0.1.0',
            buildNumber: '42',
            buildTime: '2026-11-12 19:30:05 UTC',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sure Companion'), findsOneWidget);
      expect(
        find.text(
          'Unofficial companion for Sure. Not affiliated with the Sure project.',
        ),
        findsOneWidget,
      );
      expect(find.text('0.1.0 (build 42)'), findsOneWidget);
      expect(find.text('2026-11-12 19:30:05 UTC'), findsOneWidget);
      expect(find.textContaining('AGPL-3.0'), findsOneWidget);
      expect(find.text(sourceCodeUrl), findsOneWidget);
    },
  );

  testWidgets('a local build without BUILD_TIME says "unknown"', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const AppInfo(version: '0.1.0', buildNumber: '1', buildTime: null)),
    );
    await tester.pumpAndSettle();

    expect(find.text('unknown (local build)'), findsOneWidget);
  });
}

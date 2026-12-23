// Cheap guards for rules in CLAUDE.md that are easy to break by accident.
import 'dart:io';

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/app/sure_tokens.dart';

void main() {
  test('no print/debugPrint in lib/ (use the safe logger)', () {
    final offenders = <String>[];
    final call = RegExp(r'\b(print|debugPrint)\s*\(');
    for (final file
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i].trimLeft();
        if (line.startsWith('//')) continue;
        if (call.hasMatch(line)) offenders.add('${file.path}:${i + 1}');
      }
    }
    expect(offenders, isEmpty);
  });

  test('pubspec.yaml pins exact package versions (no ^, >=, ~ ranges)', () {
    // Only lines like "  name: 1.2.3" or "  name: ^1.2.3" in the two dependency blocks.
    final lines = File('pubspec.yaml').readAsLinesSync();
    var inDeps = false;
    final ranges = <String>[];
    for (final line in lines) {
      if (RegExp(r'^(dependencies|dev_dependencies):').hasMatch(line)) {
        inDeps = true;
        continue;
      }
      if (RegExp(r'^\S').hasMatch(line)) inDeps = false;
      if (inDeps && RegExp(r'^\s+\w+:\s*["]?[\^>~<]').hasMatch(line)) {
        ranges.add(line.trim());
      }
    }
    expect(ranges, isEmpty);
  });

  test('pubspec.yaml pins Flutter and has no analytics or crash SDK', () {
    final text = File('pubspec.yaml').readAsStringSync();
    expect(
      text,
      contains(RegExp(r'^  flutter: "\d+\.\d+\.\d+"', multiLine: true)),
    );
    for (final banned in [
      'sentry',
      'firebase',
      'crashlytics',
      'analytics',
      'bugsnag',
    ]) {
      expect(text.toLowerCase().contains(banned), isFalse, reason: banned);
    }
  });

  test('only lib/api/ (and main.dart wiring) imports package:http', () {
    final offenders = <String>[];
    for (final file
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))) {
      final path = file.path.replaceAll('\\', '/');
      if (path.startsWith('lib/api/') || path == 'lib/main.dart') continue;
      if (file.readAsStringSync().contains("package:http/")) {
        offenders.add(path);
      }
    }
    expect(offenders, isEmpty, reason: 'screens never talk to the server');
  });

  test('the API key header name appears only in the API client', () {
    final offenders = <String>[];
    for (final file
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))) {
      final path = file.path.replaceAll('\\', '/');
      if (path == 'lib/api/sure_api_client.dart') continue;
      if (file.readAsStringSync().contains('X-Api-Key')) offenders.add(path);
    }
    expect(offenders, isEmpty);
  });

  test('screens and state objects never import the API layer', () {
    // Only lib/sync/ talks to the server (CLAUDE.md "Offline-first rules").
    final offenders = <String>[];
    for (final dir in ['lib/ui', 'lib/state']) {
      for (final file
          in Directory(dir)
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart'))) {
        if (RegExp(r"import '[^']*\bapi/").hasMatch(file.readAsStringSync())) {
          offenders.add(file.path);
        }
      }
    }
    expect(offenders, isEmpty);
  });

  test('only lib/data/ talks to the database packages', () {
    final offenders = <String>[];
    for (final file
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))) {
      final path = file.path.replaceAll('\\', '/');
      if (path.startsWith('lib/data/')) continue;
      final text = file.readAsStringSync();
      if (text.contains("package:drift/") ||
          text.contains("package:sqlite3/")) {
        offenders.add(path);
      }
    }
    expect(offenders, isEmpty);
  });

  test('the database is built with SQLCipher, and SQL is never logged', () {
    // Without the SQLCipher build the database file would be plain SQLite.
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(
      pubspec,
      contains(
        RegExp(
          r'hooks:\s+user_defines:\s+sqlite3:\s+source: sqlcipher',
          multiLine: true,
        ),
      ),
    );
    // Statement logging would print queries with amounts and names.
    for (final file
        in Directory('lib')
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.dart'))) {
      expect(
        file.readAsStringSync().contains(RegExp(r'logStatements:\s*true')),
        isFalse,
        reason: file.path,
      );
    }
  });

  test('the schema of the current database version is dumped', () {
    // tool/dump_schema.sh. Without the dump, no migration test can be written.
    final source = File('lib/data/db/app_database.dart').readAsStringSync();
    final version = RegExp(r'int get schemaVersion => (\d+);')
        .firstMatch(source)!
        .group(1);
    expect(
      File('drift_schemas/drift_schema_v$version.json').existsSync(),
      isTrue,
    );
  });

  androidManifestTests();
}

// Android settings that the privacy and network rules depend on.
void androidManifestTests() {
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();

  test('main manifest has INTERNET (release builds need it)', () {
    expect(manifest, contains('android.permission.INTERNET'));
  });

  test('no Google backup of app data (plan section 10)', () {
    expect(manifest, contains('android:allowBackup="false"'));
  });

  test('requests no other permissions than the three the app needs', () {
    final permissions = RegExp(r'<uses-permission android:name="([^"]+)"')
        .allMatches(manifest)
        .map((m) => m.group(1))
        .toList();
    // USE_BIOMETRIC: the fingerprint prompt of the app lock (M9).
    // POST_NOTIFICATIONS: the "entries not sent" warning of the optional
    // background check (issue #17); the app asks only when it is switched on.
    expect(permissions, [
      'android.permission.INTERNET',
      'android.permission.USE_BIOMETRIC',
      'android.permission.POST_NOTIFICATIONS',
    ]);
  });

  test('app lock: a FragmentActivity and a screen-privacy channel (M9)', () {
    final activity = File(
      'android/app/src/main/kotlin/io/github/botrops1/surecompanion/MainActivity.kt',
    ).readAsStringSync();
    // local_auth needs a FragmentActivity.
    expect(activity, contains('FlutterFragmentActivity()'));
    // Same channel name and method as lib/security/screen_privacy.dart.
    final dart = File('lib/security/screen_privacy.dart').readAsStringSync();
    expect(dart, contains("'io.github.botrops1.surecompanion/screen_privacy'"));
    expect(
      activity,
      contains('"io.github.botrops1.surecompanion/screen_privacy"'),
    );
    expect(activity, contains('"setSecure"'));
    expect(activity, contains('FLAG_SECURE'));
  });

  test('app lock grace period: a boot clock that counts sleep (issue #16)', () {
    final activity = File(
      'android/app/src/main/kotlin/io/github/botrops1/surecompanion/MainActivity.kt',
    ).readAsStringSync();
    final dart = File('lib/security/boot_clock.dart').readAsStringSync();
    expect(dart, contains("'io.github.botrops1.surecompanion/boot_clock'"));
    expect(activity, contains('"io.github.botrops1.surecompanion/boot_clock"'));
    expect(dart, contains("'elapsedRealtime'"));
    // elapsedRealtime counts the time the phone slept; uptimeMillis does not.
    expect(activity, contains('"elapsedRealtime"'));
    expect(activity, contains('SystemClock.elapsedRealtime()'));
    expect(activity, isNot(contains('uptimeMillis')));
    expect(activity, isNot(contains('currentTimeMillis')));
  });

  test(
    'widgets (issue #30): channel, methods and fields match on both sides',
    () {
      final activity = File(
        'android/app/src/main/kotlin/io/github/botrops1/surecompanion/MainActivity.kt',
      ).readAsStringSync();
      final data = File(
        'android/app/src/main/kotlin/io/github/botrops1/surecompanion/WidgetData.kt',
      ).readAsStringSync();
      final dart = File('lib/security/home_widgets.dart').readAsStringSync();
      expect(dart, contains("'io.github.botrops1.surecompanion/widgets'"));
      expect(activity, contains('"io.github.botrops1.surecompanion/widgets"'));
      for (final method in ['update', 'takeLaunchAction', 'launchAction']) {
        expect(dart, contains("'$method'"), reason: method);
        expect(activity, contains('"$method"'), reason: method);
      }
      for (final argument in ['json', 'tiles']) {
        expect(dart, contains("'$argument'"), reason: argument);
        expect(activity, contains('"$argument"'), reason: argument);
      }
      // The file the app writes and the names the widgets read.
      final snapshot = File('lib/domain/widget_snapshot.dart')
          .readAsStringSync();
      for (final field in [
        'locale',
        'locked',
        'balancesAt',
        'drafts',
        'shortcuts',
        'accounts',
        'id',
        'label',
        'name',
        'currency',
        'digits',
        'balance',
      ]) {
        expect(snapshot, contains("'$field'"), reason: field);
        expect(data, contains('"$field"'), reason: field);
      }
      // What a tap on a widget sends to the app.
      for (final word in [
        'kind',
        'shortcutId',
        'accountId',
        'add',
        'shortcut',
        'drafts',
        'account',
      ]) {
        expect(dart, contains("'$word'"), reason: word);
        expect(activity, contains('"$word"'), reason: word);
      }
    },
  );

  test('widget settings (Q40): channel, methods and fields match on both '
      'sides', () {
    String kotlin(String name) => File(
      'android/app/src/main/kotlin/io/github/botrops1/surecompanion/$name.kt',
    ).readAsStringSync();
    final activity = kotlin('WidgetSettingsActivity');
    final config = kotlin('WidgetConfig');
    final host = File('lib/security/widget_settings_host.dart')
        .readAsStringSync();
    final dart = File('lib/domain/widget_config.dart').readAsStringSync();
    final main = File('lib/main.dart').readAsStringSync();
    expect(
      main,
      contains("@pragma('vm:entry-point')\nvoid widgetSettingsMain()"),
    );
    expect(activity, contains('"widgetSettingsMain"'));
    for (final word in [
      'io.github.botrops1.surecompanion/widget_settings',
      'load',
      'preview',
      'save',
      'close',
      'snapshot',
      'config',
      'tiles',
      'width',
      'height',
      'hiddenBalances',
      'hiddenButtons',
      'picture',
    ]) {
      expect(host, contains("'$word'"), reason: word);
      expect(activity, contains('"$word"'), reason: word);
    }
    for (final word in [
      'buttons',
      'accounts',
      'total',
      'names',
      '@add',
      '@drafts',
    ]) {
      expect(dart, contains("'$word'"), reason: word);
      expect(config, contains('"$word"'), reason: word);
    }
    // The choices of widgets placed before Q40 are still read by these names.
    final data = kotlin('WidgetData');
    for (final key in ['single_', 'balance_', 'balance_mode_', 'names_']) {
      expect(data, contains('"$key\$widgetId"'), reason: key);
    }
    // One size for the pictures.
    expect(data, contains('TILE_PX = 256'));
  });

  test('widgets (Q40): the colours are those of the app', () {
    for (final (folder, palette) in [
      ('values', SureTokens.light),
      ('values-night', SureTokens.dark),
    ]) {
      final xml = File('android/app/src/main/res/$folder/widget_colors.xml')
          .readAsStringSync();
      String color(String name) =>
          RegExp('<color name="$name">#([0-9A-F]{8})</color>')
              .firstMatch(xml)!
              .group(1)!;
      String hex(Color c) =>
          c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase();
      expect(color('widget_bg'), hex(palette.container));
      expect(color('widget_text'), hex(palette.textPrimary));
      expect(color('widget_text_muted'), hex(palette.textSecondary));
      expect(color('widget_primary'), hex(palette.buttonPrimary));
      expect(color('widget_on_primary'), hex(palette.textInverse));
      expect(color('widget_success'), hex(palette.success));
      expect(color('widget_problem'), hex(palette.destructive));
    }
  });

  test('widgets: every resource the Kotlin code uses exists', () {
    // The sandbox cannot compile the Kotlin side, so this catches a typo in a
    // resource name before the CI build does.
    final dir = Directory(
      'android/app/src/main/kotlin/io/github/botrops1/surecompanion',
    );
    final code = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.kt'))
        .map((f) => f.readAsStringSync())
        .join('\n');
    final res = Directory('android/app/src/main/res')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.xml'))
        .toList();
    final resText = res.map((f) => f.readAsStringSync()).join('\n');
    String names(String folder) => res
        .where((f) => f.path.contains('/$folder'))
        .map((f) => f.uri.pathSegments.last.split('.').first)
        .join(' ');
    final layouts = names('layout/');
    final drawables = names('drawable/');
    for (final m in RegExp(
      // Not `android.R...`: those are Android's own resources.
      r'(?<!android\.)R\.(id|string|layout|drawable)\.(\w+)',
    ).allMatches(code)) {
      final kind = m.group(1)!;
      final name = m.group(2)!;
      final found = switch (kind) {
        'id' => resText.contains('@+id/$name"'),
        'string' => resText.contains('<string name="$name"'),
        'layout' => layouts.split(' ').contains(name),
        _ => drawables.split(' ').contains(name),
      };
      expect(found, isTrue, reason: 'R.$kind.$name is used but not defined');
    }
  });

  test('widgets: the providers keep their names and share one settings '
      'screen', () {
    // Android finds a placed widget by its class name.
    final providers = File(
      'android/app/src/main/kotlin/io/github/botrops1/surecompanion/SureWidget.kt',
    ).readAsStringSync();
    for (final name in [
      'ShortcutsStripWidget',
      'SingleShortcutWidget',
      'BalanceWidget',
    ]) {
      expect(manifest, contains('android:name=".$name"'), reason: name);
      expect(providers, contains('class $name :'), reason: name);
    }
    expect(manifest, contains('android:name=".WidgetSettingsActivity"'));
    for (final info in ['strip', 'single', 'balance']) {
      expect(
        File('android/app/src/main/res/xml/widget_info_$info.xml')
            .readAsStringSync(),
        contains('surecompanion.WidgetSettingsActivity"'),
      );
    }
    for (final info in ['strip', 'single', 'balance']) {
      expect(manifest, contains('@xml/widget_info_$info'));
      expect(
        File('android/app/src/main/res/xml/widget_info_$info.xml').existsSync(),
        isTrue,
      );
    }
    // The widgets never reach the server themselves: no INTERNET use in Kotlin.
    final code = Directory(
      'android/app/src/main/kotlin/io/github/botrops1/surecompanion',
    ).listSync().whereType<File>().map((f) => f.readAsStringSync()).join();
    expect(code, isNot(contains('HttpURLConnection')));
    expect(code, isNot(contains('java.net.')));
  });

  test('app lock: launch themes are AppCompat (Android 8 crash otherwise)', () {
    for (final path in [
      'android/app/src/main/res/values/styles.xml',
      'android/app/src/main/res/values-night/styles.xml',
    ]) {
      final styles = File(path).readAsStringSync();
      final launch = RegExp(r'<style name="LaunchTheme" parent="([^"]+)"')
          .firstMatch(styles)!
          .group(1)!;
      expect(launch, startsWith('@style/Theme.AppCompat'), reason: path);
    }
  });

  test('network security config trusts only system CAs', () {
    expect(
      manifest,
      contains('android:networkSecurityConfig="@xml/network_security_config"'),
    );
    final config = File(
      'android/app/src/main/res/xml/network_security_config.xml',
    ).readAsStringSync();
    expect(config, contains('<certificates src="system"'));
    expect(config, isNot(contains('src="user"')));
  });
}

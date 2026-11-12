// Cheap guards for rules in CLAUDE.md that are easy to break by accident.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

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
}

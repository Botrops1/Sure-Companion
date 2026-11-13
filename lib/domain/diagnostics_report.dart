import '../security/safe_logger.dart';

/// The text that "Copy diagnostics" puts on the clipboard (plan 10, M9): what
/// the owner pastes into a bug report.
///
/// Like the safe logger, this has **no free-text input**. A report is made of
/// - the app's version, build number and build time,
/// - [facts]: short `key=value` lines whose values are enum names, counts or
///   yes/no (the caller builds them from codes and numbers only),
/// - the last log lines, which can only hold event codes, HTTP methods, path
///   templates, status codes, counts, durations and exception type names.
///
/// So there is nowhere to put an amount, a name, a note, a key or an address.
/// `test/domain/diagnostics_report_test.dart` and the widget test of the
/// button check this with invented data.
class DiagnosticsReport {
  const DiagnosticsReport({
    required this.version,
    required this.buildNumber,
    required this.buildTime,
    required this.facts,
    required this.events,
  });

  final String version;
  final String buildNumber;

  /// null for a local build.
  final String? buildTime;

  /// In the order they are printed.
  final Map<String, String> facts;

  final List<LogEntry> events;

  /// Only these characters in a fact's value: letters, digits, `_`, `-`, `.`,
  /// `+`, `:` and `,`. Anything else is replaced, so a value that is not a code
  /// or a number (a name with a space, an address with slashes) cannot get in.
  static final RegExp _unsafe = RegExp(r'[^A-Za-z0-9_\-.+:,]');

  /// A value made of codes and numbers only. Everything else is shown as `?`.
  static String safeValue(String value) {
    final cleaned = value.replaceAll(_unsafe, '?');
    return cleaned.length > 80 ? '${cleaned.substring(0, 80)}?' : cleaned;
  }

  String format() {
    final buffer = StringBuffer()
      ..writeln('Sure Companion diagnostics')
      ..writeln('app=$version+$buildNumber built=${buildTime ?? 'local'}');
    for (final entry in facts.entries) {
      // Keys are written in code, never typed; values are cleaned anyway.
      buffer.writeln('${entry.key}=${safeValue(entry.value)}');
    }
    buffer.writeln('events=${events.length}');
    for (final event in events) {
      buffer.writeln(event.format());
    }
    return buffer.toString();
  }
}

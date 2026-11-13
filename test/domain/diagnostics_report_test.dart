import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/diagnostics_report.dart';
import 'package:sure_companion/security/safe_logger.dart';

void main() {
  DiagnosticsReport report({
    Map<String, String> facts = const {},
    List<LogEntry> events = const [],
    String? buildTime,
  }) => DiagnosticsReport(
    version: '0.1.0',
    buildNumber: '42',
    buildTime: buildTime,
    facts: facts,
    events: events,
  );

  test('starts with the app version, the build and the number of events', () {
    final text = report(buildTime: '2026-11-13 10:00:00 UTC').format();
    expect(text, startsWith('Sure Companion diagnostics\n'));
    expect(text, contains('app=0.1.0+42 built=2026-11-13 10:00:00 UTC'));
    expect(text, contains('events=0'));
  });

  test('a local build says "local"', () {
    expect(report().format(), contains('built=local'));
  });

  test('facts are printed as key=value, in order', () {
    final text = report(facts: {'connection': 'offline', 'accounts_shown': '3'})
        .format();
    expect(
      text.indexOf('connection=offline'),
      lessThan(text.indexOf('accounts_shown=3')),
    );
  });

  group('a fact value can only be a code or a number', () {
    test('letters, digits and _ - . + : , stay', () {
      expect(
        DiagnosticsReport.safeValue('pendingCreate.none:2,failed.none:1'),
        'pendingCreate.none:2,failed.none:1',
      );
    });

    test('anything else is replaced: names, addresses, amounts with signs', () {
      expect(DiagnosticsReport.safeValue('Test Wallet'), 'Test?Wallet');
      expect(
        DiagnosticsReport.safeValue('https://sure.example.org/x?y=1'),
        'https:??sure.example.org?x?y?1',
      );
      expect(DiagnosticsReport.safeValue('a@b.c'), 'a?b.c');
      expect(DiagnosticsReport.safeValue('-12,50 €'), '-12,50??');
    });

    test('a long value is cut', () {
      final value = DiagnosticsReport.safeValue('a' * 500);
      expect(value.length, lessThan(100));
    });

    test('format() cleans every value it prints', () {
      final text = report(facts: {'x': 'My Secret Name'}).format();
      expect(text, contains('x=My?Secret?Name'));
      expect(text, isNot(contains('My Secret Name')));
    });
  });

  test('the events are the safe logger lines, nothing more', () {
    final log = SafeLogger(clock: () => DateTime.utc(2026, 11, 13, 12));
    log.log(
      LogEvent.httpResponse,
      method: LogHttpMethod.post,
      pathTemplate: '/transactions',
      statusCode: 201,
      duration: const Duration(milliseconds: 80),
    );
    log.log(LogEvent.entrySaved, count: 1);
    // A path with a real id is replaced by the logger, so it cannot get in.
    log.log(LogEvent.httpResponse, pathTemplate: '/accounts/3f2a-9b');
    final text = report(events: log.entries).format();

    expect(text, contains('events=3'));
    expect(
      text,
      contains(
        '2026-11-13T12:00:00.000Z httpResponse POST /transactions status=201 ms=80',
      ),
    );
    expect(text, contains('entrySaved count=1'));
    expect(text, contains('<invalid>'));
    expect(text, isNot(contains('3f2a')));
  });
}

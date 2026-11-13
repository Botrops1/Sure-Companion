import 'package:sure_companion/security/safe_logger.dart';

/// The log as text for "nothing private is in it" checks, WITHOUT the time at
/// the start of every line. The time has microseconds, so a test that looks for
/// a number such as `7777` would fail now and then by pure chance.
String logTextWithoutTimes(SafeLogger log) =>
    log.entries.map((e) => e.format().split(' ').skip(1).join(' ')).join('\n');

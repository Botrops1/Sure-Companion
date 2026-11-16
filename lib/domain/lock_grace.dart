/// How long the app may stay in the background before the app lock asks again
/// (issue #16, Q14). A cold start always asks, whatever is chosen here.
enum LockGrace {
  /// Ask every time the app comes back (the default, and the strictest).
  everyOpen(0),

  oneMinute(60),

  fiveMinutes(300);

  const LockGrace(this.seconds);

  final int seconds;

  Duration get duration => Duration(seconds: seconds);

  /// What is stored in the `settings` table: no row for [everyOpen].
  String? get stored => this == everyOpen ? null : '$seconds';

  /// Reads a stored value. Anything unknown or damaged becomes [everyOpen]:
  /// when in doubt, ask more often, never less.
  static LockGrace fromStored(String? value) {
    for (final grace in values) {
      if (grace.stored == value) return grace;
    }
    return everyOpen;
  }
}

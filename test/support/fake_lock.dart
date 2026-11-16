import 'package:sure_companion/security/app_authenticator.dart';
import 'package:sure_companion/security/boot_clock.dart';
import 'package:sure_companion/security/screen_privacy.dart';

/// A phone whose unlock prompt does what the test says. No plugin involved.
class FakeAuthenticator implements AppAuthenticator {
  /// Does the phone have a screen lock?
  bool supported = true;

  /// What the next prompts answer. When it runs out, [fallback] is used.
  final List<AuthOutcome> answers = [];
  AuthOutcome fallback = AuthOutcome.success;

  /// How many times the prompt was shown, and with which reason text.
  int prompts = 0;
  final List<String> reasons = [];

  /// When set, a prompt waits for this to be completed (the user has not
  /// answered yet).
  Future<void>? hold;

  @override
  Future<bool> isSupported() async => supported;

  @override
  Future<AuthOutcome> authenticate(String reason) async {
    prompts++;
    reasons.add(reason);
    final waiting = hold;
    if (waiting != null) await waiting;
    return answers.isEmpty ? fallback : answers.removeAt(0);
  }
}

/// Remembers what the app asked the window to do.
class FakeScreenPrivacy implements ScreenPrivacy {
  final List<bool> calls = [];

  bool get secure => calls.isNotEmpty && calls.last;

  @override
  Future<void> setSecure(bool secure) async => calls.add(secure);
}

/// A clock the test sets by hand. [now] is the time since "boot"; null makes
/// the clock unreadable.
class FakeBootClock implements BootClock {
  Duration? now = const Duration(hours: 1);
  bool throws = false;

  void advance(Duration by) => now = now! + by;

  @override
  Future<Duration?> elapsed() async {
    if (throws) throw StateError('clock broken');
    return now;
  }
}

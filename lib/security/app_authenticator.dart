import 'package:local_auth/local_auth.dart';

/// How a try to unlock the app ended.
enum AuthOutcome {
  /// The user proved who they are (fingerprint, face, PIN, pattern or password).
  success,

  /// The user cancelled, got it wrong, or the system stopped the prompt (for
  /// example a phone call). The app stays locked.
  failed,

  /// The phone has no screen lock (or nothing the app can ask for). Nobody can
  /// be asked, so the lock cannot protect anything.
  unavailable,
}

/// Asks the phone to check the user: the only door to `local_auth`, so tests
/// and the rest of the app never touch the plugin.
abstract class AppAuthenticator {
  /// Does the phone have a screen lock (or biometrics) the app can ask for?
  Future<bool> isSupported();

  /// Shows the system prompt. [reason] is the text under its title.
  Future<AuthOutcome> authenticate(String reason);
}

/// The real thing, on `local_auth`: fingerprint or face if the phone has them,
/// with the screen-lock PIN / pattern / password as the fallback, like the
/// official Sure app (plan 10).
class LocalAuthAuthenticator implements AppAuthenticator {
  LocalAuthAuthenticator([LocalAuthentication? auth])
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<AuthOutcome> authenticate(String reason) async {
    try {
      final ok = await _auth.authenticate(localizedReason: reason);
      return ok ? AuthOutcome.success : AuthOutcome.failed;
    } on LocalAuthException catch (e) {
      // "No screen lock set" is not the user's mistake: nothing could be asked.
      if (e.code == LocalAuthExceptionCode.noCredentialsSet) {
        return AuthOutcome.unavailable;
      }
      return AuthOutcome.failed;
    } catch (_) {
      // Any other failure keeps the app locked: never open on an error.
      return AuthOutcome.failed;
    }
  }
}

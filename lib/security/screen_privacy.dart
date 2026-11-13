import 'package:flutter/services.dart';

/// Hides the app in Android's recent-apps view (and blocks screenshots) while
/// the app lock is on (plan 10: `FLAG_SECURE` only while the lock is on).
///
/// The Kotlin side is a few lines in `MainActivity.kt`. When it is missing
/// (tests, other platforms) the call does nothing, and the app works as before.
abstract class ScreenPrivacy {
  /// `true`: the window is marked secure, so the recent-apps card is blank.
  Future<void> setSecure(bool secure);
}

class PlatformScreenPrivacy implements ScreenPrivacy {
  const PlatformScreenPrivacy();

  static const MethodChannel _channel = MethodChannel(
    'io.github.botrops1.surecompanion/screen_privacy',
  );

  @override
  Future<void> setSecure(bool secure) async {
    try {
      await _channel.invokeMethod<void>('setSecure', {'secure': secure});
    } on MissingPluginException {
      // No native side here (tests, desktop): nothing to hide.
    } on PlatformException {
      // The window could not be changed. The lock itself still works.
    }
  }
}

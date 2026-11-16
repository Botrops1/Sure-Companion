import 'package:flutter/services.dart';

/// Time since the phone was switched on, **including the time it slept**.
///
/// The app lock's grace period (issue #16) needs a clock that nobody can change
/// from the phone's settings, so it is not the wall clock. Dart's `Stopwatch`
/// would not do either: on Android it can stop while the phone sleeps, so a
/// phone left in a pocket for an hour could look like "30 seconds". The Kotlin
/// side answers with `SystemClock.elapsedRealtime()`, which counts sleep.
///
/// A reboot starts the app fresh (a cold start always asks), and the value is
/// only ever kept in memory.
abstract class BootClock {
  /// Null when the clock cannot be read: the lock then asks (fail closed).
  Future<Duration?> elapsed();
}

class PlatformBootClock implements BootClock {
  const PlatformBootClock();

  static const MethodChannel _channel = MethodChannel(
    'io.github.botrops1.surecompanion/boot_clock',
  );

  @override
  Future<Duration?> elapsed() async {
    try {
      final millis = await _channel.invokeMethod<int>('elapsedRealtime');
      return millis == null ? null : Duration(milliseconds: millis);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    } catch (_) {
      return null;
    }
  }
}

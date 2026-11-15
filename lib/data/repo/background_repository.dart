import '../../domain/background_alert.dart';
import 'settings_repository.dart';

/// What the background check (issue #17) keeps in the `settings` table: the
/// user's switch, and the last warning that was shown (so it is not repeated).
/// No schema change: two key/value rows. Nothing here holds content.
class BackgroundRepository {
  BackgroundRepository(this._settings);

  final SettingsRepository _settings;

  /// `on` when the user switched the background check on; no row = off.
  static const String enabledKey = 'background_check';

  /// `<reason name>|<time as UTC ISO text>` of the last warning shown.
  static const String lastAlertKey = 'background_last_alert';

  Future<bool> enabled() async => await _settings.get(enabledKey) == 'on';

  Future<void> setEnabled(bool on) async {
    // Switching off also forgets the last warning: switching on later starts clean.
    await _settings.setAll({
      enabledKey: on ? 'on' : null,
      if (!on) lastAlertKey: null,
    });
  }

  Future<ShownAlert?> lastAlert() async {
    final text = await _settings.get(lastAlertKey);
    if (text == null) return null;
    final parts = text.split('|');
    if (parts.length != 2) return null;
    final reason = BackgroundAlertReason.fromName(parts[0]);
    final at = DateTime.tryParse(parts[1]);
    if (reason == null || at == null) return null;
    return ShownAlert(reason, at);
  }

  Future<void> rememberAlert(BackgroundAlertReason reason, DateTime at) =>
      _settings.set(
        lastAlertKey,
        '${reason.name}|${at.toUtc().toIso8601String()}',
      );

  Future<void> forgetAlert() => _settings.set(lastAlertKey, null);
}

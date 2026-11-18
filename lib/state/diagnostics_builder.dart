import '../app/app_info.dart';
import '../domain/diagnostics_report.dart';
import '../security/safe_logger.dart';
import 'accounts_controller.dart';
import 'connection_controller.dart';
import 'entries_controller.dart';
import 'lock_controller.dart';

/// Collects what "Copy diagnostics" needs from the app's state. Only codes and
/// numbers are read here: never a name, an amount, a note or an address.
DiagnosticsReport buildDiagnostics({
  required AppInfo info,
  required ConnectionController connection,
  required AccountsController accounts,
  required EntriesController entries,
  required LockController lock,
  required SafeLogger logger,
  String? numberFormatOverride,
}) {
  // How many entries are in each state, and which error codes they carry.
  final states = <String, int>{};
  final errors = <String, int>{};
  for (final e in entries.notSynced) {
    final state = '${e.syncState.name}.${e.attempt.name}';
    states[state] = (states[state] ?? 0) + 1;
    final code = e.lastError;
    if (code != null) {
      final safe = _errorCodePattern.hasMatch(code) ? code : 'other';
      errors[safe] = (errors[safe] ?? 0) + 1;
    }
  }
  String counts(Map<String, int> map) => map.isEmpty
      ? 'none'
      : (map.entries.toList()..sort((a, b) => a.key.compareTo(b.key)))
            .map((e) => '${e.key}:${e.value}')
            .join(',');

  final active = connection.activeAddress;
  return DiagnosticsReport(
    version: info.version,
    buildNumber: info.buildNumber,
    buildTime: info.buildTime,
    facts: {
      'connection': connection.phase.name,
      // The kind of address (tailscale / homeNetwork / secure), never the text.
      'via': active == null ? 'none' : active.address.kind.name,
      'addresses': '${connection.settings.addresses.length}',
      'accounts_added': '${accounts.added.length}',
      'accounts_on_home': '${accounts.onHome.length}',
      'entries_not_synced': counts(states),
      'entry_errors': counts(errors),
      'history_entries': '${entries.history.length}',
      'app_lock': lock.enabled ? 'on' : 'off',
      'app_lock_grace_seconds': '${lock.grace.seconds}',
      'number_format': numberFormatOverride ?? 'family',
    },
    events: logger.entries,
  );
}

/// Codes such as `server_error` or `differs_from_server`. A value that does not
/// look like one (it could come from the server) is counted as `other`.
final RegExp _errorCodePattern = RegExp(r'^[a-z][a-z_]{0,39}$');

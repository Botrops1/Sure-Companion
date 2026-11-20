import 'package:flutter/material.dart';

import '../state/connection_controller.dart';

/// The three looks of the status line at the top of home (issue #41), plus the
/// red look of a real problem (a key that no longer works, ...).
enum StatusTone {
  /// Connected: green.
  online,

  /// Not connected and nothing waits: grey.
  offline,

  /// Not connected and entries wait to be sent (or a problem): red.
  alert,
}

/// Picks the look from the connection phase and how many entries are not on the
/// server yet (waiting plus those that need the user).
StatusTone statusTone(ConnectionPhase phase, int pending) {
  switch (phase) {
    case ConnectionPhase.connected:
      return StatusTone.online;
    case ConnectionPhase.offline:
      return pending > 0 ? StatusTone.alert : StatusTone.offline;
    case ConnectionPhase.keyRejected:
    case ConnectionPhase.forbidden:
    case ConnectionPhase.rateLimited:
    case ConnectionPhase.wrongFamily:
    case ConnectionPhase.serverProblem:
    case ConnectionPhase.certificateProblem:
    case ConnectionPhase.insecureAddress:
      return StatusTone.alert;
    case ConnectionPhase.unchecked:
    case ConnectionPhase.loading:
    case ConnectionPhase.noKey:
    case ConnectionPhase.storageError:
    case ConnectionPhase.databaseError:
      return StatusTone.offline;
  }
}

/// The colour of a tone. The greens match the income amounts, so both stay
/// readable on the dark (default) and the light theme.
Color statusColor(BuildContext context, StatusTone tone) {
  final theme = Theme.of(context);
  final dark = theme.brightness == Brightness.dark;
  switch (tone) {
    case StatusTone.online:
      return dark ? Colors.green.shade400 : Colors.green.shade800;
    case StatusTone.offline:
      return theme.colorScheme.onSurfaceVariant;
    case StatusTone.alert:
      return theme.colorScheme.error;
  }
}

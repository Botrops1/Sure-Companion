import '../state/connection_controller.dart';
import '../state/sync_controller.dart';
import '../sync/queue_sync.dart';
import 'background_check.dart';

/// What the background check does to send: the same code as the app's sync
/// (connection check, then the queue; no month download, to keep it short).
/// Never throws for a server problem: the result says what the rules need.
Future<SendAttemptResult> sendWaitingWith(
  ConnectionController connection,
  SyncController sync,
) async {
  await connection.load();
  await sync.syncNow();
  return SendAttemptResult(
    keyProblem: isKeyProblem(connection.phase, sync.lastStop),
  );
}

/// Did the send fail because of the key or the family (only the owner can fix
/// that), as opposed to no network, a busy server or a server error?
bool isKeyProblem(ConnectionPhase phase, QueueStop stop) {
  switch (phase) {
    case ConnectionPhase.noKey:
    case ConnectionPhase.keyRejected:
    case ConnectionPhase.forbidden:
    case ConnectionPhase.wrongFamily:
      return true;
    case ConnectionPhase.loading:
    case ConnectionPhase.storageError:
    case ConnectionPhase.databaseError:
    case ConnectionPhase.unchecked:
    case ConnectionPhase.connected:
    case ConnectionPhase.offline:
    case ConnectionPhase.certificateProblem:
    case ConnectionPhase.insecureAddress:
    case ConnectionPhase.rateLimited:
    case ConnectionPhase.serverProblem:
      break;
  }
  return stop == QueueStop.unauthorized || stop == QueueStop.forbidden;
}

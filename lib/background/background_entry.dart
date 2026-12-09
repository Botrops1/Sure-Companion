import 'package:workmanager/workmanager.dart';

import '../api/app_api_client.dart';
import '../app/sync_stack.dart';
import '../data/db/database_holder.dart';
import '../data/db/database_opener.dart';
import '../data/repo/background_repository.dart';
import '../data/repo/diagnostics_repository.dart';
import '../data/repo/settings_repository.dart';
import '../security/safe_logger.dart';
import '../security/secret_store.dart';
import 'alert_notifier.dart';
import 'background_check.dart';
import 'send_waiting.dart';

/// The task name Android passes back to [backgroundDispatcher].
const String backgroundTaskName = 'background_check';

/// Where Android starts the app's code when the repeating check is due (issue
/// #17). It runs in its own Dart isolate with no screen. It must be a
/// top-level function with this annotation, or release builds would remove it.
@pragma('vm:entry-point')
void backgroundDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    await runBackgroundCheck();
    // Always "done": the repeating job comes back by itself, and a retry
    // sooner than that would only cause more requests.
    return true;
  });
}

/// One background check with the real database, server and notification.
/// Never throws.
Future<BackgroundOutcome> runBackgroundCheck() async {
  final log = SafeLogger.instance;
  final secrets = FlutterSecretStore();
  DatabaseHolder? database;
  SyncStack? stack;
  try {
    // The background never sets anything up: without a database key the app
    // has not been started yet (or was reset), and opening would create or
    // delete files.
    if (!isValidDatabaseKey(await secrets.read(databaseKeyName))) {
      return BackgroundOutcome.nothingToDo;
    }
    final holder = DatabaseHolder.encrypted(secrets);
    database = holder;
    final built = SyncStack(
      api: createAppApiClient(),
      secrets: secrets,
      database: holder,
    );
    stack = built;
    final check = BackgroundCheck(
      settings: BackgroundRepository(SettingsRepository(holder)),
      entries: built.entries,
      notifier: LocalAlertNotifier(),
      sendWaiting: () => sendWaitingWith(built.connection, built.sync),
    );
    return await check.run();
  } catch (e, s) {
    log.log(LogEvent.backgroundCheckDone, error: e, stack: s);
    return BackgroundOutcome.failed;
  } finally {
    stack?.sync.dispose();
    await _saveLog(database, log);
    try {
      await database?.close();
    } catch (_) {}
  }
}

/// The background run's events go to the same saved list as the app's, so
/// "Copy diagnostics" shows them. A failure here is ignored.
Future<void> _saveLog(DatabaseHolder? database, SafeLogger log) async {
  if (database == null) return;
  try {
    await DiagnosticsRepository(database).append(log.takeUnsaved());
  } catch (_) {}
}

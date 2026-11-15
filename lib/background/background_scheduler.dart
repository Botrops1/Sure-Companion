import 'package:workmanager/workmanager.dart';

import '../domain/background_alert.dart';
import 'background_entry.dart';

/// Asks Android to run the background check now and then (issue #17). The only
/// place that talks to the `workmanager` package; tests use a fake.
abstract class BackgroundScheduler {
  /// Starts (or refreshes) the repeating check. Safe to call again and again.
  Future<void> schedule();

  /// Stops the repeating check.
  Future<void> cancel();
}

class WorkmanagerScheduler implements BackgroundScheduler {
  /// The name Android knows the repeating job by.
  static const String uniqueName = 'sure_companion_background_check';

  @override
  Future<void> schedule() async {
    // Tells the plugin which function to start in the background.
    await Workmanager().initialize(backgroundDispatcher);
    await Workmanager().registerPeriodicTask(
      uniqueName,
      backgroundTaskName,
      frequency: BackgroundRules.checkEvery,
      // "update" keeps the original timing when the app starts again.
      existingWorkPolicy: ExistingPeriodicWorkPolicy.update,
      // No network is required on purpose: with no network the check still
      // warns about entries that waited more than a day. Not on a low battery.
      constraints: Constraints(
        networkType: NetworkType.notRequired,
        requiresBatteryNotLow: true,
      ),
    );
  }

  @override
  Future<void> cancel() => Workmanager().cancelByUniqueName(uniqueName);
}

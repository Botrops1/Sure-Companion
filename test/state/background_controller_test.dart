// The switch for the background check (issue #17): off by default, asks for the
// notification permission first, and never leaves a switch on that does nothing.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/repo/background_repository.dart';
import 'package:sure_companion/domain/background_alert.dart';
import 'package:sure_companion/state/background_controller.dart';

import '../support/app_env.dart';

void main() {
  late AppEnv env;
  late BackgroundController controller;

  setUp(() async {
    env = AppEnv();
    controller = env.newBackground();
    await controller.load();
  });
  tearDown(() => env.dispose());

  BackgroundRepository repo() => BackgroundRepository(env.settings);

  test('it is off by default and nothing is scheduled', () async {
    expect(controller.enabled, isFalse);
    expect(env.scheduler.scheduled, 0);
    expect(env.notifier.permissionAsked, 0);
  });

  test(
    'switching on asks for the permission, stores the choice and schedules',
    () async {
      expect(await controller.enable(), BackgroundEnableResult.enabled);

      expect(env.notifier.permissionAsked, 1);
      expect(controller.enabled, isTrue);
      expect(env.scheduler.scheduled, 1);
      expect(await repo().enabled(), isTrue);
    },
  );

  test('without the permission it stays off and schedules nothing', () async {
    env.notifier.permission = false;

    expect(await controller.enable(), BackgroundEnableResult.permissionDenied);

    expect(controller.enabled, isFalse);
    expect(env.scheduler.scheduled, 0);
    expect(await repo().enabled(), isFalse);
    expect(
      env.log.entries.map((e) => e.event.name),
      contains('notificationPermissionDenied'),
    );
  });

  test('when Android cannot schedule it, the switch is not left on', () async {
    env.scheduler.failWith = StateError('no scheduler');

    expect(await controller.enable(), BackgroundEnableResult.failed);

    expect(controller.enabled, isFalse);
    expect(await repo().enabled(), isFalse);
  });

  test('switching off cancels the job, removes the notification and forgets the last warning', () async {
    await controller.enable();
    await repo().rememberAlert(
      BackgroundAlertReason.keyProblem,
      DateTime.utc(2026, 11, 15),
    );

    expect(await controller.disable(), isTrue);

    expect(controller.enabled, isFalse);
    expect(env.scheduler.cancelled, 1);
    expect(env.notifier.cleared, 1);
    expect(await repo().enabled(), isFalse);
    expect(await repo().lastAlert(), isNull);
  });

  test('the choice survives a restart, and the job is refreshed (an update must not lose it)', () async {
    await controller.enable();
    env.scheduler.scheduled = 0;

    final restarted = env.newBackground();
    await restarted.load();

    expect(restarted.enabled, isTrue);
    expect(env.scheduler.scheduled, 1);
  });

  test('a restart with the switch off schedules nothing', () async {
    final restarted = env.newBackground();
    await restarted.load();
    expect(restarted.enabled, isFalse);
    expect(env.scheduler.scheduled, 0);
  });

  test(
    'coming back to the app removes a warning, but only when it is on',
    () async {
      await controller.appResumed();
      expect(env.notifier.cleared, 0);

      await controller.enable();
      await controller.appResumed();
      expect(env.notifier.cleared, 1);
    },
  );

  test(
    'a second tap while the permission dialog is open does nothing',
    () async {
      final first = controller.enable();
      expect(await controller.enable(), BackgroundEnableResult.failed);
      await first;
      expect(env.notifier.permissionAsked, 1);
    },
  );

  group('BackgroundRepository', () {
    test('the last warning round-trips, and junk reads as "none"', () async {
      final at = DateTime.utc(2026, 11, 15, 9, 30);
      await repo().rememberAlert(BackgroundAlertReason.waitingLong, at);
      final back = await repo().lastAlert();
      expect(back!.reason, BackgroundAlertReason.waitingLong);
      expect(back.at.toUtc(), at);

      for (final junk in [
        '',
        'x',
        'waitingLong',
        'nope|2026-11-15T00:00:00Z',
        'waitingLong|not a date',
        'a|b|c',
      ]) {
        await env.settings.set(BackgroundRepository.lastAlertKey, junk);
        expect(await repo().lastAlert(), isNull, reason: junk);
      }
    });
  });
}

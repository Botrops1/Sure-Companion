// The app lock (M9, plan 10, Q14): every rule of LockController, with a fake
// unlock prompt and an in-memory database.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/data/db/database_holder.dart';
import 'package:sure_companion/data/db/database_opener.dart';
import 'package:sure_companion/data/repo/preferences_repository.dart';
import 'package:sure_companion/data/repo/settings_repository.dart';
import 'package:sure_companion/domain/lock_grace.dart';
import 'package:sure_companion/security/app_authenticator.dart';
import 'package:sure_companion/state/lock_controller.dart';

import '../support/app_env.dart';
import '../support/test_database.dart';

void main() {
  late AppEnv env;
  late LockController lock;

  setUp(() {
    env = AppEnv();
    lock = env.newLock();
    addTearDown(env.dispose);
  });

  group('lock off', () {
    test(
      'the app opens without asking, and the window is not secure',
      () async {
        await lock.load();
        expect(lock.phase, LockPhase.unlocked);
        expect(lock.enabled, isFalse);
        expect(env.authenticator.prompts, 0);
        expect(env.screenPrivacy.secure, isFalse);
      },
    );

    test('going to the background changes nothing', () async {
      await lock.load();
      lock.appPaused();
      await lock.appResumed();
      expect(lock.phase, LockPhase.unlocked);
      expect(env.authenticator.prompts, 0);
    });

    test('before the setting is read, nothing is shown (loading)', () {
      expect(lock.phase, LockPhase.loading);
    });
  });

  group('switching it on', () {
    test('asks once, then stores it and marks the window secure', () async {
      await lock.load();
      final result = await lock.enable();

      expect(result, LockEnableResult.enabled);
      expect(env.authenticator.prompts, 1, reason: 'proves the prompt works');
      expect(lock.enabled, isTrue);
      expect(lock.phase, LockPhase.unlocked, reason: 'the user is in the app');
      expect(await env.preferences.appLockEnabled(), isTrue);
      expect(env.screenPrivacy.secure, isTrue);
    });

    test('a failed or cancelled prompt leaves the lock off', () async {
      await lock.load();
      env.authenticator.answers.add(AuthOutcome.failed);
      final result = await lock.enable();

      expect(result, LockEnableResult.failed);
      expect(lock.enabled, isFalse);
      expect(await env.preferences.appLockEnabled(), isFalse);
      expect(env.screenPrivacy.secure, isFalse);
    });

    test(
      'a phone without a screen lock: refused, with its own result',
      () async {
        await lock.load();
        env.authenticator.supported = false;
        final result = await lock.enable();

        expect(result, LockEnableResult.unsupported);
        expect(env.authenticator.prompts, 0, reason: 'nothing to ask');
        expect(lock.enabled, isFalse);
        expect(await env.preferences.appLockEnabled(), isFalse);
      },
    );

    test(
      'the plugin reporting "no credentials" counts as unsupported',
      () async {
        await lock.load();
        env.authenticator.fallback = AuthOutcome.unavailable;
        expect(await lock.enable(), LockEnableResult.unsupported);
        expect(lock.enabled, isFalse);
      },
    );

    test('an error from the prompt leaves the lock off', () async {
      final throwing = LockController(
        env.preferences,
        _ThrowingAuthenticator(),
        env.screenPrivacy,
        logger: env.log,
      );
      await throwing.load();
      expect(await throwing.enable(), LockEnableResult.failed);
      expect(throwing.enabled, isFalse);
    });
  });

  group('cold start with the lock on', () {
    setUp(() async {
      await env.preferences.setAppLockEnabled(true);
    });

    test(
      'locked at once, the window is secure, one prompt, then open',
      () async {
        await lock.load();
        expect(env.screenPrivacy.secure, isTrue);
        expect(env.authenticator.prompts, 1);
        expect(lock.phase, LockPhase.unlocked);
      },
    );

    test('the prompt carries the reason text the screen set', () async {
      lock.localizedReason = 'Translated reason';
      await lock.load();
      expect(env.authenticator.reasons, ['Translated reason']);
    });

    test('a failed try keeps it locked; "Unlock" asks again', () async {
      env.authenticator.answers.add(AuthOutcome.failed);
      await lock.load();
      expect(lock.phase, LockPhase.locked);
      expect(lock.lastTryFailed, isTrue);
      expect(env.authenticator.prompts, 1, reason: 'no endless re-asking');

      await lock.unlock();
      expect(env.authenticator.prompts, 2);
      expect(lock.phase, LockPhase.unlocked);
      expect(lock.lastTryFailed, isFalse);
    });

    test(
      'an error while asking keeps it locked (never opens on an error)',
      () async {
        final throwing = LockController(
          env.preferences,
          _ThrowingAuthenticator(),
          env.screenPrivacy,
          logger: env.log,
        );
        await throwing.load();
        expect(throwing.phase, LockPhase.locked);
        expect(throwing.lastTryFailed, isTrue);
      },
    );

    test(
      'while the prompt is open a second unlock does not ask again',
      () async {
        final answer = Completer<void>();
        env.authenticator.hold = answer.future;
        final first = lock.load();
        await Future<void>.delayed(Duration.zero);
        expect(lock.busy, isTrue);
        await lock.unlock();
        expect(env.authenticator.prompts, 1);

        answer.complete();
        await first;
        expect(lock.phase, LockPhase.unlocked);
        expect(lock.busy, isFalse);
      },
    );

    test(
      'no screen lock on the phone: opens (nobody can be asked), and says so',
      () async {
        env.authenticator.supported = false;
        await lock.load();
        expect(lock.phase, LockPhase.unlocked);
        expect(lock.noScreenLock, isTrue);
        expect(env.authenticator.prompts, 0);
        expect(lock.enabled, isTrue, reason: 'the setting itself is kept');
      },
    );
  });

  group('every open', () {
    setUp(() async {
      await env.preferences.setAppLockEnabled(true);
      await lock.load();
      expect(lock.phase, LockPhase.unlocked);
      env.authenticator.prompts = 0;
    });

    test(
      'the background locks at once, but asks only on the way back',
      () async {
        lock.appPaused();
        expect(lock.phase, LockPhase.locked);
        expect(env.authenticator.prompts, 0, reason: 'nobody is looking yet');

        await lock.appResumed();
        expect(env.authenticator.prompts, 1);
        expect(lock.phase, LockPhase.unlocked);
      },
    );

    test('a second trip locks again', () async {
      for (var i = 0; i < 3; i++) {
        lock.appPaused();
        expect(lock.phase, LockPhase.locked);
        await lock.appResumed();
        expect(lock.phase, LockPhase.unlocked);
      }
      expect(env.authenticator.prompts, 3);
    });

    test('a refused prompt on the way back keeps it locked', () async {
      lock.appPaused();
      env.authenticator.answers.add(AuthOutcome.failed);
      await lock.appResumed();
      expect(lock.phase, LockPhase.locked);
      // Coming back to the front again asks again.
      await lock.appResumed();
      expect(lock.phase, LockPhase.unlocked);
    });

    test('resuming without having been away asks nothing', () async {
      await lock.appResumed();
      expect(env.authenticator.prompts, 0);
    });

    test(
      'going to the background while the prompt is open does not break it',
      () async {
        lock.appPaused();
        final answer = Completer<void>();
        env.authenticator.hold = answer.future;
        final unlocking = lock.unlock();
        await Future<void>.delayed(Duration.zero);
        lock.appPaused(); // the system prompt took the focus away
        expect(lock.phase, LockPhase.locked);
        answer.complete();
        await unlocking;
        expect(lock.phase, LockPhase.unlocked);
      },
    );
  });

  group('grace period (issue #16)', () {
    const minute = Duration(minutes: 1);

    Future<void> startWith(LockGrace grace) async {
      await env.preferences.setAppLockEnabled(true);
      await env.preferences.setAppLockGrace(grace);
      await lock.load();
      expect(lock.phase, LockPhase.unlocked);
      env.authenticator.prompts = 0;
    }

    test(
      'the default is "every time": nothing stored, nothing changes',
      () async {
        expect(await env.preferences.appLockGrace(), LockGrace.everyOpen);
        await startWith(LockGrace.everyOpen);
        lock.appPaused();
        expect(lock.phase, LockPhase.locked);
      },
    );

    test('a short trip inside the grace period asks nothing', () async {
      await startWith(LockGrace.oneMinute);
      lock.appPaused();
      expect(
        lock.phase,
        LockPhase.unlocked,
        reason: 'still open in the pocket',
      );
      env.bootClock.advance(const Duration(seconds: 59));
      await lock.appResumed();
      expect(lock.phase, LockPhase.unlocked);
      expect(env.authenticator.prompts, 0);
    });

    test('exactly at the limit, and longer, it asks', () async {
      await startWith(LockGrace.oneMinute);
      lock.appPaused();
      env.bootClock.advance(minute);
      await lock.appResumed();
      expect(env.authenticator.prompts, 1);
      expect(lock.phase, LockPhase.unlocked);

      lock.appPaused();
      env.bootClock.advance(const Duration(hours: 8));
      env.authenticator.answers.add(AuthOutcome.failed);
      await lock.appResumed();
      expect(lock.phase, LockPhase.locked);
      expect(env.authenticator.prompts, 2);
    });

    test('five minutes: 4 minutes is fine, 5 asks', () async {
      await startWith(LockGrace.fiveMinutes);
      lock.appPaused();
      env.bootClock.advance(const Duration(minutes: 4));
      await lock.appResumed();
      expect(env.authenticator.prompts, 0);

      lock.appPaused();
      env.bootClock.advance(const Duration(minutes: 5));
      await lock.appResumed();
      expect(env.authenticator.prompts, 1);
    });

    test('the time is counted from the last time the app left', () async {
      await startWith(LockGrace.oneMinute);
      lock.appPaused();
      env.bootClock.advance(const Duration(seconds: 40));
      await lock.appResumed();
      env.bootClock.advance(const Duration(minutes: 10)); // app was in front
      lock.appPaused();
      env.bootClock.advance(const Duration(seconds: 40));
      await lock.appResumed();
      expect(env.authenticator.prompts, 0);
    });

    test('a second "paused" without a resume keeps the first time', () async {
      await startWith(LockGrace.oneMinute);
      lock.appPaused();
      env.bootClock.advance(const Duration(seconds: 50));
      lock.appPaused();
      env.bootClock.advance(const Duration(seconds: 50));
      await lock.appResumed();
      expect(env.authenticator.prompts, 1);
    });

    test('while it decides, the content stays hidden', () async {
      await startWith(LockGrace.oneMinute);
      lock.appPaused();
      final phases = <LockPhase>[];
      lock.addListener(() => phases.add(lock.phase));
      await lock.appResumed();
      expect(phases.first, LockPhase.checking);
      expect(phases.last, LockPhase.unlocked);
      expect(phases, isNot(contains(LockPhase.locked)));
    });

    test('a cold start always asks, whatever the grace period', () async {
      await env.preferences.setAppLockEnabled(true);
      await env.preferences.setAppLockGrace(LockGrace.fiveMinutes);
      await lock.load();
      expect(env.authenticator.prompts, 1);
      expect(env.screenPrivacy.secure, isTrue);
    });

    test(
      'the window stays secure while the app waits in the background',
      () async {
        await startWith(LockGrace.oneMinute);
        lock.appPaused();
        expect(env.screenPrivacy.secure, isTrue);
      },
    );

    test('a clock that cannot be read means "ask"', () async {
      await startWith(LockGrace.oneMinute);
      env.bootClock.now = null;
      lock.appPaused();
      await lock.appResumed();
      expect(env.authenticator.prompts, 1);
    });

    test('a clock that throws means "ask"', () async {
      await startWith(LockGrace.oneMinute);
      lock.appPaused();
      env.bootClock.throws = true;
      await lock.appResumed();
      expect(env.authenticator.prompts, 1);
    });

    test(
      'a clock that reads only at the end (null before) means "ask"',
      () async {
        await startWith(LockGrace.oneMinute);
        env.bootClock.now = null;
        lock.appPaused();
        await Future<void>.delayed(Duration.zero);
        env.bootClock.now = const Duration(hours: 2);
        await lock.appResumed();
        expect(env.authenticator.prompts, 1);
      },
    );

    test('a clock that went backwards means "ask"', () async {
      await startWith(LockGrace.oneMinute);
      lock.appPaused();
      env.bootClock.now = const Duration(minutes: 1);
      await lock.appResumed();
      expect(env.authenticator.prompts, 1);
    });

    test('without any clock the grace period never applies', () async {
      final noClock = LockController(
        env.preferences,
        env.authenticator,
        env.screenPrivacy,
        logger: env.log,
      );
      await env.preferences.setAppLockEnabled(true);
      await env.preferences.setAppLockGrace(LockGrace.fiveMinutes);
      await noClock.load();
      noClock.appPaused();
      expect(noClock.phase, LockPhase.locked);
    });

    test('leaving again while it decides locks at once', () async {
      await startWith(LockGrace.oneMinute);
      lock.appPaused();
      final resuming = lock.appResumed();
      expect(lock.phase, LockPhase.checking);
      lock.appPaused(); // back to the background before the check ends
      expect(lock.phase, LockPhase.locked);
      await resuming;
      expect(lock.phase, LockPhase.locked, reason: 'the old check gave up');
      expect(
        env.authenticator.prompts,
        0,
        reason: 'asked only on the way back',
      );
      await lock.appResumed();
      expect(env.authenticator.prompts, 1);
    });

    test('a refused prompt after the grace period keeps it locked', () async {
      await startWith(LockGrace.oneMinute);
      lock.appPaused();
      env.bootClock.advance(minute);
      env.authenticator.answers.add(AuthOutcome.failed);
      await lock.appResumed();
      expect(lock.phase, LockPhase.locked);
      expect(lock.lastTryFailed, isTrue);
    });

    test('switching the lock off clears the timing', () async {
      await startWith(LockGrace.oneMinute);
      lock.appPaused();
      await lock.disable();
      await lock.appResumed();
      expect(lock.phase, LockPhase.unlocked);
      expect(env.authenticator.prompts, 0);
    });

    test('setGrace stores the choice; it survives a restart', () async {
      await startWith(LockGrace.everyOpen);
      await lock.setGrace(LockGrace.fiveMinutes);
      expect(lock.grace, LockGrace.fiveMinutes);
      expect(await env.preferences.appLockGrace(), LockGrace.fiveMinutes);

      final restarted = env.newLock();
      await restarted.load();
      expect(restarted.grace, LockGrace.fiveMinutes);
    });

    test('choosing "every time" again removes the stored row', () async {
      await startWith(LockGrace.oneMinute);
      await lock.setGrace(LockGrace.everyOpen);
      expect(
        await env.settings.get(PreferencesRepository.appLockGraceKey),
        isNull,
      );
    });

    test('a damaged stored value counts as "every time"', () async {
      await env.settings.set(PreferencesRepository.appLockGraceKey, 'forever');
      expect(await env.preferences.appLockGrace(), LockGrace.everyOpen);
      await env.settings.set(PreferencesRepository.appLockGraceKey, '-5');
      expect(await env.preferences.appLockGrace(), LockGrace.everyOpen);
    });
  });

  group('switching it off', () {
    test(
      'stores it, clears the window flag, and the background does not lock',
      () async {
        await lock.load();
        await lock.enable();
        await lock.disable();

        expect(lock.enabled, isFalse);
        expect(await env.preferences.appLockEnabled(), isFalse);
        expect(env.screenPrivacy.secure, isFalse);
        lock.appPaused();
        expect(lock.phase, LockPhase.unlocked);
      },
    );
  });

  group('the setting cannot be read', () {
    test('stays locked, then recovers on "Try again"', () async {
      var failing = true;
      final good = memoryHolder();
      final holder = DatabaseHolder(() async {
        if (failing) throw const DatabaseOpenException();
        return good.get();
      });
      final preferences = PreferencesRepository(SettingsRepository(holder));
      await preferences.setAppLockEnabled(true).onError((_, _) {});
      final broken = LockController(
        preferences,
        env.authenticator,
        env.screenPrivacy,
        logger: env.log,
      );

      await broken.load();
      expect(broken.phase, LockPhase.locked, reason: 'never open on an error');
      expect(broken.loadFailed, isTrue);
      expect(env.authenticator.prompts, 0);

      // The database comes back, with the lock switched on in it.
      failing = false;
      await preferences.setAppLockEnabled(true);
      await broken.load();
      expect(broken.loadFailed, isFalse);
      expect(env.authenticator.prompts, 1, reason: 'the lock is on: asked');
      expect(broken.phase, LockPhase.unlocked);
    });

    test('unlock() on a failed load tries to read the setting again', () async {
      var failing = true;
      final good = memoryHolder();
      final holder = DatabaseHolder(() async {
        if (failing) throw const DatabaseOpenException();
        return good.get();
      });
      final preferences = PreferencesRepository(SettingsRepository(holder));
      final broken = LockController(
        preferences,
        env.authenticator,
        env.screenPrivacy,
        logger: env.log,
      );
      await broken.load();
      failing = false;
      await broken.unlock();
      expect(broken.loadFailed, isFalse);
      expect(broken.phase, LockPhase.unlocked, reason: 'lock is off in the db');
    });
  });

  group('logging', () {
    test(
      'only event codes: no text from the prompt, nothing private',
      () async {
        await env.preferences.setAppLockEnabled(true);
        env.authenticator.answers.add(AuthOutcome.failed);
        await lock.load();
        await lock.unlock();
        lock.appPaused();
        final lines = env.log.entries.map((e) => e.format()).join('\n');
        expect(lines, contains('appLocked'));
        expect(lines, contains('unlockFailed'));
        expect(lines, contains('appUnlocked'));
      },
    );
  });
}

class _ThrowingAuthenticator implements AppAuthenticator {
  @override
  Future<bool> isSupported() async => true;

  @override
  Future<AuthOutcome> authenticate(String reason) =>
      throw StateError('prompt exploded');
}

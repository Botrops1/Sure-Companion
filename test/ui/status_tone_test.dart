// Issue #41: which look the status line gets for each connection phase.
import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/state/connection_controller.dart';
import 'package:sure_companion/ui/status_tone.dart';

void main() {
  group('statusTone', () {
    test('connected is online, whatever is pending', () {
      expect(statusTone(ConnectionPhase.connected, 0), StatusTone.online);
      expect(statusTone(ConnectionPhase.connected, 3), StatusTone.online);
    });

    test(
      'a problem with an entry makes even an online line red (issue #46)',
      () {
        expect(
          statusTone(ConnectionPhase.connected, 1, hasProblem: true),
          StatusTone.alert,
        );
        expect(
          statusTone(ConnectionPhase.offline, 0, hasProblem: true),
          StatusTone.alert,
        );
        expect(
          statusTone(ConnectionPhase.connected, 0),
          StatusTone.online,
          reason: 'no problem: still green',
        );
      },
    );

    test('offline is grey when nothing is pending, red when something is', () {
      expect(statusTone(ConnectionPhase.offline, 0), StatusTone.offline);
      expect(statusTone(ConnectionPhase.offline, 1), StatusTone.alert);
      expect(statusTone(ConnectionPhase.offline, 12), StatusTone.alert);
    });

    test('a real problem is always red', () {
      for (final phase in [
        ConnectionPhase.keyRejected,
        ConnectionPhase.forbidden,
        ConnectionPhase.rateLimited,
        ConnectionPhase.wrongFamily,
        ConnectionPhase.serverProblem,
      ]) {
        expect(statusTone(phase, 0), StatusTone.alert, reason: '$phase');
      }
    });

    test('before the first check it is neutral', () {
      for (final phase in [
        ConnectionPhase.unchecked,
        ConnectionPhase.loading,
        ConnectionPhase.noKey,
      ]) {
        expect(statusTone(phase, 0), StatusTone.offline, reason: '$phase');
      }
    });
  });
}

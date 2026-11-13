import '../api/api_result.dart';
import '../api/family_settings.dart';
import '../api/sure_api_client.dart';
import '../data/repo/connection_repository.dart';
import '../domain/server_address.dart';

/// The address the app decided to use for this run.
class AddressChoice {
  const AddressChoice(this.address);
  final ServerAddress address;
  String get text => address.text;
}

/// What the sync layer needs to talk to the server for one run: the address
/// that was checked (family included) and the key. Held in memory for the
/// duration of the run only.
class ServerSession {
  const ServerSession(this.choice, this.apiKey);
  final AddressChoice choice;
  final String apiKey;
}

enum ConnectionOutcome {
  /// The key works and belongs to [ConnectionReport.family].
  connected,

  /// No address answered `/up` (or the connection broke twice in a row).
  offline,

  /// HTTP 401. Keep everything and ask for a new key (plan 6.3).
  keyRejected,

  /// HTTP 403: the key is not allowed to read the family settings.
  forbidden,

  /// HTTP 429 (hosted Sure only).
  rateLimited,

  /// 5xx, a redirect, or an answer that is not from Sure v0.7.6.
  serverProblem,
}

class ConnectionReport {
  const ConnectionReport(
    this.outcome, {
    this.choice,
    this.family,
    this.failure,
  });

  final ConnectionOutcome outcome;

  /// The address that answered. Set whenever one answered, even if the key was
  /// then refused.
  final AddressChoice? choice;
  final FamilySettings? family;
  final ApiFailure? failure;
}

/// What a failed request means for the connection (plan 6.3).
ConnectionOutcome outcomeFor(ApiFailure failure) => switch (failure.kind) {
  ApiFailureKind.unauthorized => ConnectionOutcome.keyRejected,
  ApiFailureKind.forbidden => ConnectionOutcome.forbidden,
  ApiFailureKind.rateLimited => ConnectionOutcome.rateLimited,
  ApiFailureKind.network || ApiFailureKind.timeout => ConnectionOutcome.offline,
  _ => ConnectionOutcome.serverProblem,
};

/// Picks the server address and checks the key (plan 9.1, 6.2 step 2).
/// Lives in `lib/sync/` because it talks to the server.
class ConnectionService {
  ConnectionService(this._client);

  final SureApiClient _client;

  /// For the "test" button next to an address.
  Future<bool> probe(ServerAddress address) => _client.probe(address);

  /// Tries the last address that worked first, then the others in the user's
  /// order. The first one whose `/up` answers is used. `null`: none answered.
  Future<AddressChoice?> chooseAddress(ConnectionSettings settings) async {
    final usable = <ServerAddress>[
      for (final check in settings.checks)
        if (check.address != null) check.address!,
    ];
    final last = settings.lastWorkingAddress;
    final ordered = <ServerAddress>[
      ...usable.where((a) => a.text == last),
      ...usable.where((a) => a.text != last),
    ];
    for (final address in ordered) {
      if (await _client.probe(address)) return AddressChoice(address);
    }
    return null;
  }

  /// Chooses an address and asks the server about [apiKey]. If the connection
  /// breaks after an address was chosen, it chooses once more (plan 9.1).
  Future<ConnectionReport> verifyKey(
    ConnectionSettings settings,
    String apiKey,
  ) async {
    ConnectionReport? last;
    for (var attempt = 0; attempt < 2; attempt++) {
      final choice = await chooseAddress(settings);
      if (choice == null) {
        return const ConnectionReport(ConnectionOutcome.offline);
      }

      final result = await _client.fetchFamilySettings(choice.address, apiKey);
      switch (result) {
        case ApiOk(:final value):
          return ConnectionReport(
            ConnectionOutcome.connected,
            choice: choice,
            family: value,
          );
        case ApiErr(:final failure):
          final outcome = outcomeFor(failure);
          last = ConnectionReport(outcome, choice: choice, failure: failure);
          if (outcome != ConnectionOutcome.offline) return last;
      }
    }
    return last!;
  }
}

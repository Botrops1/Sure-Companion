import '../api/api_credential.dart';
import '../api/api_login.dart';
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

/// A server certificate the app refused at an address (plan 9.2). Nothing was
/// sent to that address.
class UntrustedCertificate {
  const UntrustedCertificate(this.address, this.fingerprint);

  final ServerAddress address;

  /// SHA-256 fingerprint of the certificate the server showed. For the user
  /// to compare; never logged.
  final String fingerprint;

  /// The address had a trusted certificate, and the server now shows another
  /// one. (Otherwise the certificate is simply not trusted yet.)
  bool get changed => address.pin != null;
}

/// The result of looking for an address that answers: [choice] when one
/// answered. Otherwise [untrusted] tells if one of them was refused for its
/// certificate (the first such address).
class AddressSearch {
  const AddressSearch({this.choice, this.untrusted, this.onlyInsecure = false});

  final AddressChoice? choice;
  final UntrustedCertificate? untrusted;

  /// Nothing was tried: every saved address is an old `http://` one, which is
  /// no longer used (plan 9.2).
  final bool onlyInsecure;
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

  /// No address could be used, and at least one showed a certificate the app
  /// does not trust (new, or changed). Nothing was sent (plan 9.2).
  certificateProblem,

  /// Every saved address is an old `http://` one, which is no longer used.
  /// Nothing was tried; the user has to add the `https://` address.
  insecureAddress,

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
    this.untrusted,
  });

  final ConnectionOutcome outcome;

  /// Set for [ConnectionOutcome.certificateProblem].
  final UntrustedCertificate? untrusted;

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

/// How a sign-in with email and password ended (issue #15).
enum SignInOutcome {
  signedIn,

  /// The password was right; the account needs the code from its
  /// authenticator app. Ask for it and call again with the same password.
  needsCode,
  wrongCredentials,

  /// A code was sent and the server did not accept it.
  wrongCode,

  /// HTTP 403: the server does not allow email and password logins.
  loginDisabled,
  offline,

  /// See [ConnectionOutcome.certificateProblem]. Nothing was sent.
  certificateProblem,

  /// See [ConnectionOutcome.insecureAddress]. Nothing was sent.
  insecureAddress,
  rateLimited,
  serverProblem,
}

class SignInReport {
  const SignInReport(
    this.outcome, {
    this.choice,
    this.credential,
    this.refreshToken,
  });

  final SignInOutcome outcome;

  /// The address that answered, when one did.
  final AddressChoice? choice;

  /// Set when [outcome] is [SignInOutcome.signedIn]: the access token as the
  /// string the app keeps and passes around as "the key" ([ApiCredential]).
  final String? credential;
  final String? refreshToken;
}

/// How asking for a new token pair ended (issue #15).
enum RefreshState {
  refreshed,

  /// The server refused the refresh token: the login has ended.
  rejected,

  /// The server could not be asked (network, timeout, 5xx). Says nothing about
  /// the token.
  unreachable,
}

class RefreshReport {
  const RefreshReport(this.state, {this.credential, this.refreshToken});

  final RefreshState state;
  final String? credential;
  final String? refreshToken;
}

/// Picks the server address and checks the key (plan 9.1, 6.2 step 2).
/// Lives in `lib/sync/` because it talks to the server.
class ConnectionService {
  ConnectionService(this._client, {this.appVersion = 'unknown'});

  final SureApiClient _client;

  /// Sent to the server with a login (issue #15), for its list of devices.
  final String appVersion;

  /// Is [credential] a login's access token rather than an API key?
  static bool isLoginCredential(String credential) =>
      ApiCredential.isLoginToken(credential);

  DeviceInfo _device(String deviceId) =>
      DeviceInfo(deviceId: deviceId, appVersion: appVersion);

  /// For the "test" button next to an address.
  Future<ProbeResult> probe(ServerAddress address) => _client.probe(address);

  /// Tries the last address that worked first, then the others in the user's
  /// order. The first one whose `/up` answers is used.
  Future<AddressSearch> chooseAddress(ConnectionSettings settings) async {
    final usable = <ServerAddress>[
      for (final check in settings.checks)
        if (check.address != null) check.address!,
    ];
    if (usable.isEmpty && settings.addresses.isNotEmpty) {
      return const AddressSearch(onlyInsecure: true);
    }
    final last = settings.lastWorkingAddress;
    final ordered = <ServerAddress>[
      ...usable.where((a) => a.text == last),
      ...usable.where((a) => a.text != last),
    ];
    UntrustedCertificate? untrusted;
    for (final address in ordered) {
      final result = await _client.probe(address);
      if (result.isReachable) {
        return AddressSearch(choice: AddressChoice(address));
      }
      if (result.outcome == ProbeOutcome.untrustedCertificate) {
        untrusted ??= UntrustedCertificate(address, result.fingerprint!);
      }
    }
    return AddressSearch(untrusted: untrusted);
  }

  /// Email and password login (issue #15). Chooses an address, then asks the
  /// server once. The password is never kept: it only goes into this request.
  Future<SignInReport> signIn(
    ConnectionSettings settings, {
    required String email,
    required String password,
    String? otpCode,
    required String deviceId,
  }) async {
    final search = await chooseAddress(settings);
    final choice = search.choice;
    if (choice == null) {
      return SignInReport(
        search.onlyInsecure
            ? SignInOutcome.insecureAddress
            : search.untrusted != null
            ? SignInOutcome.certificateProblem
            : SignInOutcome.offline,
      );
    }
    final result = await _client.login(
      choice.address,
      email: email,
      password: password,
      otpCode: otpCode,
      device: _device(deviceId),
    );
    switch (result) {
      case ApiOk(:final value):
        return SignInReport(
          SignInOutcome.signedIn,
          choice: choice,
          credential: ApiCredential.forLoginToken(value.accessToken),
          refreshToken: value.refreshToken,
        );
      case ApiErr(:final failure):
        final outcome = switch (failure.kind) {
          ApiFailureKind.unauthorized =>
            otpCode != null
                // The password was accepted in the step before; only the code
                // can be wrong now.
                ? SignInOutcome.wrongCode
                : (failure.mfaRequired
                      ? SignInOutcome.needsCode
                      : SignInOutcome.wrongCredentials),
          ApiFailureKind.forbidden => SignInOutcome.loginDisabled,
          ApiFailureKind.rateLimited => SignInOutcome.rateLimited,
          ApiFailureKind.network ||
          ApiFailureKind.timeout => SignInOutcome.offline,
          _ => SignInOutcome.serverProblem,
        };
        return SignInReport(outcome, choice: choice);
    }
  }

  /// Exchanges a refresh token for a new pair (issue #15). The caller stores
  /// the new pair at once: the server ended the old one.
  Future<RefreshReport> refreshLogin(
    AddressChoice choice, {
    required String refreshToken,
    required String deviceId,
  }) async {
    final result = await _client.refreshLogin(
      choice.address,
      refreshToken: refreshToken,
      device: _device(deviceId),
    );
    switch (result) {
      case ApiOk(:final value):
        return RefreshReport(
          RefreshState.refreshed,
          credential: ApiCredential.forLoginToken(value.accessToken),
          refreshToken: value.refreshToken,
        );
      case ApiErr(:final failure):
        final refused =
            failure.kind == ApiFailureKind.unauthorized ||
            failure.kind == ApiFailureKind.forbidden ||
            failure.kind == ApiFailureKind.rejected;
        return RefreshReport(
          refused ? RefreshState.rejected : RefreshState.unreachable,
        );
    }
  }

  /// Chooses an address and asks the server about [apiKey]. If the connection
  /// breaks after an address was chosen, it chooses once more (plan 9.1).
  Future<ConnectionReport> verifyKey(
    ConnectionSettings settings,
    String apiKey,
  ) async {
    ConnectionReport? last;
    for (var attempt = 0; attempt < 2; attempt++) {
      final search = await chooseAddress(settings);
      final choice = search.choice;
      if (choice == null) {
        if (search.onlyInsecure) {
          return const ConnectionReport(ConnectionOutcome.insecureAddress);
        }
        final untrusted = search.untrusted;
        return untrusted != null
            ? ConnectionReport(
                ConnectionOutcome.certificateProblem,
                untrusted: untrusted,
              )
            : const ConnectionReport(ConnectionOutcome.offline);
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

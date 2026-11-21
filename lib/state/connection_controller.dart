import 'package:flutter/foundation.dart';

import '../data/db/database_opener.dart';
import '../data/repo/connection_repository.dart';
import '../domain/probe_result.dart';
import '../domain/server_address.dart';
import '../security/safe_logger.dart';
import '../security/secret_store.dart';
import '../sync/server_data_sync.dart';
import '../sync/connection_service.dart';

/// What the app knows about its connection to the server.
enum ConnectionPhase {
  /// Reading the phone's secure storage.
  loading,

  /// The secure storage could not be read or written. Nothing was deleted.
  storageError,

  /// The local database could not be opened. Nothing was deleted.
  databaseError,

  /// No API key stored yet (first start, or the key was removed).
  noKey,

  /// A key is stored; the first check of this start has not finished.
  unchecked,
  connected,
  offline,

  /// No address could be used, and one showed a certificate the app does not
  /// trust (new, or changed). Nothing was sent. See
  /// [ConnectionController.untrustedCertificate].
  certificateProblem,

  /// Every saved address is an old `http://` one, which is no longer used.
  /// Nothing was sent; the user has to add the `https://` address.
  insecureAddress,

  /// HTTP 401. The key stays stored until the user replaces or removes it.
  keyRejected,
  forbidden,
  rateLimited,

  /// The address answered with another family than the stored one (plan 6.2).
  wrongFamily,
  serverProblem,
}

/// Result of entering a key.
enum KeySubmitResult {
  success,

  /// The key is valid but belongs to another family than before. Ask the
  /// user, then call again with `allowFamilyChange: true`.
  needsFamilyConfirmation,
  invalidFormat,
  offline,

  /// The server's certificate is not trusted (yet). Nothing was sent.
  certificateProblem,

  /// Only old `http://` addresses are saved. Nothing was sent.
  insecureAddress,
  rejected,
  forbidden,
  rateLimited,
  serverProblem,
}

/// Result of signing in with email and password (issue #15).
enum SignInResult {
  success,

  /// The password was right and the account needs its two-factor code. Ask for
  /// it and call again with the same email and password.
  needsCode,

  /// The login worked, but the family is another one than before. Ask the
  /// user, then call [ConnectionController.confirmPendingSignIn] (or
  /// [ConnectionController.discardPendingSignIn]).
  needsFamilyConfirmation,
  invalidFormat,
  wrongCredentials,
  wrongCode,
  loginDisabled,
  offline,

  /// The server's certificate is not trusted (yet). Nothing was sent.
  certificateProblem,

  /// Only old `http://` addresses are saved. Nothing was sent.
  insecureAddress,
  rateLimited,
  serverProblem,
}

/// The result of [ConnectionController.openSession].
class SessionOpening {
  const SessionOpening(this.phase, [this.session]);

  /// Where the connection stands. [session] is set only when this is
  /// [ConnectionPhase.connected].
  final ConnectionPhase phase;
  final ServerSession? session;
}

class ConnectionController extends ChangeNotifier {
  ConnectionController(
    this._repo,
    this._service,
    this._sync, {
    SafeLogger? logger,
    DateTime Function()? clock,
    this.resumeThrottle = const Duration(seconds: 60),
  }) : _log = logger ?? SafeLogger.instance,
       _clock = clock ?? DateTime.now;

  final ConnectionRepository _repo;
  final ConnectionService _service;
  final ServerDataSync _sync;
  final SafeLogger _log;
  final DateTime Function() _clock;

  /// A check on app resume is skipped if the last one was this recent
  /// (plan 6.1).
  final Duration resumeThrottle;

  ConnectionPhase _phase = ConnectionPhase.loading;
  ConnectionSettings _settings = const ConnectionSettings();
  bool _hasKey = false;
  bool _usesLogin = false;
  bool _checking = false;
  bool _checkAgain = false;
  bool _refreshLookupsNext = false;
  Future<void>? _running;
  AddressChoice? _active;
  UntrustedCertificate? _untrusted;
  DateTime? _lastCheckedAt;

  /// A login that worked but waits for the "different family" answer. Kept in
  /// memory only, so a one-time code is not asked for twice.
  _PendingSignIn? _pendingSignIn;

  ConnectionPhase get phase => _phase;
  ConnectionSettings get settings => _settings;
  bool get hasKey => _hasKey;

  /// The stored credential is an email and password login (issue #15), not an
  /// API key. Only meaningful while [hasKey].
  bool get usesLogin => _hasKey && _usesLogin;

  /// A check is running right now.
  bool get isChecking => _checking;

  /// The address in use, when the server answered at the last check.
  AddressChoice? get activeAddress => _active;

  /// The certificate refused at the last check, for
  /// [ConnectionPhase.certificateProblem].
  UntrustedCertificate? get untrustedCertificate => _untrusted;
  DateTime? get lastCheckedAt => _lastCheckedAt;

  /// Family name for display only. Never logged.
  String? get familyName => _settings.familyName;

  void _set(ConnectionPhase phase) {
    _phase = phase;
    notifyListeners();
  }

  /// The two kinds of "the phone's storage failed". Nothing is deleted for
  /// either; the user can try again.
  static bool _isStorageFailure(Object e) =>
      e is SecretStoreException || e is DatabaseOpenException;

  ConnectionPhase _storageFailurePhase(Object e) {
    if (e is DatabaseOpenException) return ConnectionPhase.databaseError;
    _log.log(LogEvent.storageError);
    return ConnectionPhase.storageError;
  }

  /// Reads the stored settings, then (with a key) checks the connection in
  /// the background. The home screen is usable before the check ends.
  Future<void> load() async {
    _phase = ConnectionPhase.loading;
    notifyListeners();
    try {
      _settings = await _repo.load();
      final stored = await _repo.readApiKey();
      _hasKey = stored != null;
      _usesLogin =
          stored != null && ConnectionService.isLoginCredential(stored);
    } catch (e) {
      if (!_isStorageFailure(e)) rethrow;
      _set(_storageFailurePhase(e));
      return;
    }
    if (!_hasKey) {
      _set(ConnectionPhase.noKey);
      return;
    }
    _set(ConnectionPhase.unchecked);
    await checkConnection(force: true);
  }

  /// Chooses an address and asks the server about the stored key.
  /// [force]: ignore the resume throttle (start, pull to refresh, buttons).
  /// [refreshLookups]: download the categories even if they are recent (pull
  /// to refresh).
  ///
  /// The returned future completes when the check that was running (or that
  /// this call started) has finished, so a caller can wait for the result.
  Future<void> checkConnection({
    bool force = false,
    bool refreshLookups = false,
  }) {
    if (!_hasKey) return Future.value();
    if (refreshLookups) _refreshLookupsNext = true;
    final running = _running;
    if (running != null) {
      if (force) _checkAgain = true;
      return running;
    }
    final last = _lastCheckedAt;
    if (!force && last != null && _clock().difference(last) < resumeThrottle) {
      return Future.value();
    }
    return _running = _runChecks();
  }

  Future<void> _runChecks() async {
    _checking = true;
    notifyListeners();
    try {
      do {
        _checkAgain = false;
        await _checkOnce();
      } while (_checkAgain);
    } catch (e) {
      if (!_isStorageFailure(e)) rethrow;
      _phase = _storageFailurePhase(e);
    } finally {
      _checking = false;
      _running = null;
      notifyListeners();
    }
  }

  /// For sending an entry: makes sure the connection was checked in the last
  /// minute (a check that is running is waited for, an old one is repeated),
  /// then hands out the address that was checked and the key. When the phone
  /// is not connected, [SessionOpening.session] is null and the phase says why.
  Future<SessionOpening> openSession() async {
    final before = _lastCheckedAt;
    await checkConnection();
    if (_phase != ConnectionPhase.connected && _lastCheckedAt == before) {
      // The last answer is old news (the check was skipped by the throttle):
      // try again now.
      await checkConnection(force: true);
    }
    final choice = _active;
    if (_phase != ConnectionPhase.connected || choice == null) {
      return SessionOpening(_phase);
    }
    final String? key;
    try {
      key = await _repo.readApiKey();
    } catch (e) {
      if (!_isStorageFailure(e)) rethrow;
      _set(_storageFailurePhase(e));
      return SessionOpening(_phase);
    }
    if (key == null) {
      _hasKey = false;
      _set(ConnectionPhase.noKey);
      return SessionOpening(_phase);
    }
    return SessionOpening(_phase, ServerSession(choice, key));
  }

  Future<void> _checkOnce() async {
    var key = await _repo.readApiKey();
    if (key == null) {
      _hasKey = false;
      _phase = ConnectionPhase.noKey;
      return;
    }
    var report = await _service.verifyKey(_settings, key);
    if (report.outcome == ConnectionOutcome.keyRejected &&
        report.choice != null &&
        ConnectionService.isLoginCredential(key)) {
      // A login's token lasts 30 days (issue #15). Try to get a new one before
      // telling the user the login ended.
      final refreshed = await _refreshLogin(report.choice!);
      switch (refreshed) {
        case RefreshState.refreshed:
          key = (await _repo.readApiKey()) ?? key;
          report = await _service.verifyKey(_settings, key);
        case RefreshState.unreachable:
          // Not the token's fault: the server could not be asked.
          report = ConnectionReport(
            ConnectionOutcome.offline,
            choice: report.choice,
          );
        case RefreshState.rejected:
          break;
      }
    }
    _lastCheckedAt = _clock();
    _active = report.choice;
    _untrusted = report.untrusted;
    if (report.choice != null) await _rememberWorking(report.choice!);

    if (report.outcome != ConnectionOutcome.connected) {
      _phase = _phaseFor(report.outcome);
      return;
    }

    final family = report.family!;
    final stored = _settings.familyId;
    if (stored != null && stored != family.id) {
      _log.log(LogEvent.familyMismatch);
      _phase = ConnectionPhase.wrongFamily;
      return;
    }
    if (stored == null || _settings.familyName != family.name) {
      await _repo.saveFamily(family.id, family.name);
      _settings = _settings.copyWith(
        familyId: () => family.id,
        familyName: () => family.name,
      );
    }
    final forceLookups = _refreshLookupsNext;
    _refreshLookupsNext = false;
    _phase = _phaseFor(
      await _sync.run(report.choice!, key, family, forceLookups: forceLookups),
    );
  }

  ConnectionPhase _phaseFor(ConnectionOutcome outcome) {
    switch (outcome) {
      case ConnectionOutcome.connected:
        return ConnectionPhase.connected;
      case ConnectionOutcome.offline:
        return ConnectionPhase.offline;
      case ConnectionOutcome.certificateProblem:
        return ConnectionPhase.certificateProblem;
      case ConnectionOutcome.insecureAddress:
        return ConnectionPhase.insecureAddress;
      case ConnectionOutcome.keyRejected:
        _log.log(LogEvent.keyRejected);
        return ConnectionPhase.keyRejected;
      case ConnectionOutcome.forbidden:
        return ConnectionPhase.forbidden;
      case ConnectionOutcome.rateLimited:
        return ConnectionPhase.rateLimited;
      case ConnectionOutcome.serverProblem:
        return ConnectionPhase.serverProblem;
    }
  }

  Future<void> _rememberWorking(AddressChoice choice) async {
    if (_settings.lastWorkingAddress == choice.text) return;
    _settings = _settings.copyWith(lastWorkingAddress: () => choice.text);
    await _repo.saveSettings(_settings);
  }

  // ---- addresses -----------------------------------------------------------

  /// Adds an address if it passes the rule (plan 9.2). Returns why not,
  /// or `null` when it was added.
  Future<AddressRejection?> addAddress(String text) async {
    if (_settings.addresses.length >= ServerAddress.maxAddresses) {
      return AddressRejection.tooMany;
    }
    final check = ServerAddress.parse(text);
    if (check.rejection != null) return check.rejection;
    final normalised = check.address!.text;
    if (_settings.addresses.contains(normalised)) {
      return AddressRejection.duplicate;
    }
    await _saveSettings(
      _settings.copyWith(addresses: [..._settings.addresses, normalised]),
    );
    return null;
  }

  /// Removes the address and the certificate trusted for it, so adding it
  /// again asks again.
  Future<void> removeAddress(int index) async {
    final list = [..._settings.addresses];
    final removed = list.removeAt(index);
    final pins = {..._settings.pins}..remove(removed);
    await _saveSettings(_settings.copyWith(addresses: list, pins: pins));
  }

  /// Moves an address up (`-1`) or down (`+1`) in the preferred order.
  Future<void> moveAddress(int index, int delta) async {
    final target = index + delta;
    if (target < 0 || target >= _settings.addresses.length) return;
    final list = [..._settings.addresses];
    list.insert(target, list.removeAt(index));
    await _saveSettings(_settings.copyWith(addresses: list));
  }

  /// The "test" button: is `/up` answered at this address? Also tells when
  /// its certificate is not trusted, so the user can compare and trust it.
  Future<ProbeResult> testAddress(int index) async {
    final address = _settings.checks[index].address;
    if (address == null) return ProbeResult.unreachable;
    return _service.probe(address);
  }

  /// The user compared [fingerprint] with the one from their server setup and
  /// trusts it for the address at [index] (plan 9.2). Replaces a certificate
  /// trusted before. Only this exact certificate is trusted from now on.
  Future<void> trustCertificate(int index, String fingerprint) async {
    final pin = ServerAddress.normalisePin(fingerprint);
    if (pin == null || index < 0 || index >= _settings.addresses.length) {
      return;
    }
    final text = _settings.addresses[index];
    await _saveSettings(
      _settings.copyWith(pins: {..._settings.pins, text: pin}),
    );
    _log.log(LogEvent.certificateTrusted);
  }

  Future<void> _saveSettings(ConnectionSettings next) async {
    try {
      await _repo.saveSettings(next);
    } catch (e) {
      if (!_isStorageFailure(e)) rethrow;
      _set(_storageFailurePhase(e));
      return;
    }
    _settings = next;
    notifyListeners();
  }

  // ---- key -----------------------------------------------------------------

  /// Header values must be plain visible ASCII. Anything else is a paste error.
  static final RegExp _keyPattern = RegExp(r'^[\x21-\x7E]{1,512}$');

  /// Checks [rawKey] against the server and stores it only if it works.
  /// The old key is untouched until the new one has been accepted.
  Future<KeySubmitResult> submitKey(
    String rawKey, {
    bool allowFamilyChange = false,
  }) async {
    final key = rawKey.trim();
    // A string with the login prefix would be sent as a login token. Only the
    // sign-in code makes those.
    if (!_keyPattern.hasMatch(key) ||
        ConnectionService.isLoginCredential(key)) {
      return KeySubmitResult.invalidFormat;
    }
    return _adoptCredential(key, allowFamilyChange: allowFamilyChange);
  }

  /// Checks [credential] (an API key, or a login's access token) with the
  /// server and stores it only if it works.
  Future<KeySubmitResult> _adoptCredential(
    String key, {
    String? refreshToken,
    bool allowFamilyChange = false,
  }) async {
    final report = await _service.verifyKey(_settings, key);
    if (report.choice != null) await _rememberWorking(report.choice!);

    switch (report.outcome) {
      case ConnectionOutcome.offline:
        return KeySubmitResult.offline;
      case ConnectionOutcome.certificateProblem:
        return KeySubmitResult.certificateProblem;
      case ConnectionOutcome.insecureAddress:
        return KeySubmitResult.insecureAddress;
      case ConnectionOutcome.keyRejected:
        return KeySubmitResult.rejected;
      case ConnectionOutcome.forbidden:
        return KeySubmitResult.forbidden;
      case ConnectionOutcome.rateLimited:
        return KeySubmitResult.rateLimited;
      case ConnectionOutcome.serverProblem:
        return KeySubmitResult.serverProblem;
      case ConnectionOutcome.connected:
        break;
    }

    final family = report.family!;
    final stored = _settings.familyId;
    if (stored != null && stored != family.id && !allowFamilyChange) {
      return KeySubmitResult.needsFamilyConfirmation;
    }
    try {
      await _repo.saveKey(
        apiKey: key,
        familyId: family.id,
        familyName: family.name,
        refreshToken: refreshToken,
      );
      // The user confirmed a different family: what was downloaded for the
      // old one must not stay (it would show up as "not found on the server").
      if (stored != null && stored != family.id) {
        await _sync.forgetCachedData();
      }
    } catch (e) {
      if (!_isStorageFailure(e)) rethrow;
      _set(_storageFailurePhase(e));
      return KeySubmitResult.serverProblem;
    }
    _log.log(LogEvent.keyStored);
    _settings = _settings.copyWith(
      familyId: () => family.id,
      familyName: () => family.name,
    );
    _hasKey = true;
    _usesLogin = ConnectionService.isLoginCredential(key);
    _active = report.choice;
    _lastCheckedAt = _clock();
    _set(ConnectionPhase.connected);

    // The key is valid and saved. Download the accounts right away so the
    // home screen is filled. A failure here does not undo the saved key; the
    // home screen shows what went wrong.
    _checking = true;
    notifyListeners();
    try {
      _phase = _phaseFor(
        await _sync.run(report.choice!, key, family, forceLookups: true),
      );
    } catch (e) {
      if (!_isStorageFailure(e)) rethrow;
      _phase = _storageFailurePhase(e);
    } finally {
      _checking = false;
      notifyListeners();
    }
    return KeySubmitResult.success;
  }

  // ---- email and password (issue #15) --------------------------------------

  /// Signs in with email and password, then handles the token like a key: it
  /// is checked against the server first and stored only if it works. The email
  /// and password are used for this one request and never stored; only the
  /// tokens the server returns are.
  ///
  /// [otpCode] is the two-factor code, sent in a second call after
  /// [SignInResult.needsCode].
  Future<SignInResult> signIn({
    required String email,
    required String password,
    String? otpCode,
    bool allowFamilyChange = false,
  }) async {
    final trimmedEmail = email.trim();
    final code = otpCode?.trim();
    if (trimmedEmail.isEmpty || password.isEmpty) {
      return SignInResult.invalidFormat;
    }
    _pendingSignIn = null;

    final SignInReport report;
    try {
      report = await _service.signIn(
        _settings,
        email: trimmedEmail,
        password: password,
        otpCode: (code == null || code.isEmpty) ? null : code,
        deviceId: await _repo.deviceId(),
      );
    } catch (e) {
      if (!_isStorageFailure(e)) rethrow;
      _set(_storageFailurePhase(e));
      return SignInResult.serverProblem;
    }
    if (report.choice != null) await _rememberWorking(report.choice!);

    switch (report.outcome) {
      case SignInOutcome.signedIn:
        break;
      case SignInOutcome.needsCode:
        return SignInResult.needsCode;
      case SignInOutcome.wrongCredentials:
        return SignInResult.wrongCredentials;
      case SignInOutcome.wrongCode:
        return SignInResult.wrongCode;
      case SignInOutcome.loginDisabled:
        return SignInResult.loginDisabled;
      case SignInOutcome.offline:
        return SignInResult.offline;
      case SignInOutcome.certificateProblem:
        return SignInResult.certificateProblem;
      case SignInOutcome.insecureAddress:
        return SignInResult.insecureAddress;
      case SignInOutcome.rateLimited:
        return SignInResult.rateLimited;
      case SignInOutcome.serverProblem:
        return SignInResult.serverProblem;
    }

    final pending = _PendingSignIn(report.credential!, report.refreshToken);
    return _finishSignIn(pending, allowFamilyChange: allowFamilyChange);
  }

  Future<SignInResult> _finishSignIn(
    _PendingSignIn pending, {
    required bool allowFamilyChange,
  }) async {
    final result = await _adoptCredential(
      pending.credential,
      refreshToken: pending.refreshToken,
      allowFamilyChange: allowFamilyChange,
    );
    switch (result) {
      case KeySubmitResult.success:
        _pendingSignIn = null;
        _log.log(LogEvent.signedIn);
        return SignInResult.success;
      case KeySubmitResult.needsFamilyConfirmation:
        _pendingSignIn = pending;
        return SignInResult.needsFamilyConfirmation;
      case KeySubmitResult.offline:
        return SignInResult.offline;
      case KeySubmitResult.certificateProblem:
        return SignInResult.certificateProblem;
      case KeySubmitResult.insecureAddress:
        return SignInResult.insecureAddress;
      case KeySubmitResult.rateLimited:
        return SignInResult.rateLimited;
      case KeySubmitResult.invalidFormat:
      case KeySubmitResult.rejected:
      case KeySubmitResult.forbidden:
      case KeySubmitResult.serverProblem:
        // A token the server just handed out was refused: nothing the user can
        // fix by retyping.
        return SignInResult.serverProblem;
    }
  }

  /// The user agreed to use the other family (after
  /// [SignInResult.needsFamilyConfirmation]).
  Future<SignInResult> confirmPendingSignIn() async {
    final pending = _pendingSignIn;
    if (pending == null) return SignInResult.serverProblem;
    return _finishSignIn(pending, allowFamilyChange: true);
  }

  /// The user said no: the tokens are forgotten.
  void discardPendingSignIn() => _pendingSignIn = null;

  /// Gets a new token pair for a stored login. The old pair is ended by the
  /// server, so the new one is stored before anything else uses it.
  Future<RefreshState> _refreshLogin(AddressChoice choice) async {
    final String? refreshToken;
    final String deviceId;
    try {
      refreshToken = await _repo.readRefreshToken();
      if (refreshToken == null) return RefreshState.rejected;
      deviceId = await _repo.deviceId();
    } catch (e) {
      if (!_isStorageFailure(e)) rethrow;
      return RefreshState.unreachable;
    }
    final report = await _service.refreshLogin(
      choice,
      refreshToken: refreshToken,
      deviceId: deviceId,
    );
    if (report.state != RefreshState.refreshed) {
      _log.log(LogEvent.loginRefreshFailed);
      return report.state;
    }
    try {
      await _repo.saveRefreshedLogin(
        credential: report.credential!,
        refreshToken: report.refreshToken,
      );
    } catch (e) {
      if (!_isStorageFailure(e)) rethrow;
      return RefreshState.unreachable;
    }
    _log.log(LogEvent.loginRefreshed);
    return RefreshState.refreshed;
  }

  /// "Refresh login" in the settings: asks the server for a new token pair now
  /// (issue #15), then checks the connection with it. [RefreshState.rejected]
  /// means the login has ended and the user has to sign in again; nothing is
  /// deleted either way.
  Future<RefreshState> refreshLoginNow() async {
    if (!usesLogin) return RefreshState.rejected;
    final choice = _active ?? (await _service.chooseAddress(_settings)).choice;
    if (choice == null) return RefreshState.unreachable;
    final state = await _refreshLogin(choice);
    if (state == RefreshState.refreshed) await checkConnection(force: true);
    return state;
  }

  /// Removes the key from the phone. Addresses and (later) waiting entries
  /// stay. The family id stays too, so a key of another family is noticed.
  Future<void> removeKey() async {
    try {
      await _repo.removeKey();
    } catch (e) {
      if (!_isStorageFailure(e)) rethrow;
      _set(_storageFailurePhase(e));
      return;
    }
    _log.log(LogEvent.keyRemoved);
    _hasKey = false;
    _usesLogin = false;
    _active = null;
    _untrusted = null;
    _lastCheckedAt = null;
    _set(ConnectionPhase.noKey);
  }
}

/// A login that worked, held until the user answers the "different family" question.
class _PendingSignIn {
  const _PendingSignIn(this.credential, this.refreshToken);
  final String credential;
  final String? refreshToken;
}

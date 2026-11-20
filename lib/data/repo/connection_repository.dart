import 'dart:convert';

import 'package:uuid/uuid.dart';

import '../../domain/server_address.dart';
import '../../security/safe_logger.dart';
import '../../security/secret_store.dart';
import 'settings_repository.dart';

/// Connection settings that are not secret keys. Never contains the API key.
class ConnectionSettings {
  const ConnectionSettings({
    this.addresses = const [],
    this.pins = const {},
    this.lastWorkingAddress,
    this.familyId,
    this.familyName,
  });

  /// Up to [ServerAddress.maxAddresses] normalised addresses, in the user's
  /// order. Kept as text; every use goes through [ServerAddress.parse].
  final List<String> addresses;

  /// Trusted certificate fingerprints by address text (plan 9.2): the user
  /// compared and trusted these. Not secret, but they decide whom the key is
  /// sent to, so they live in the encrypted database.
  final Map<String, String> pins;

  /// Tried first at the next start (plan 9.1).
  final String? lastWorkingAddress;

  /// Set when a key was accepted. Used to notice a wrong address (plan 6.2).
  final String? familyId;
  final String? familyName;

  /// Each stored address checked against the rule, with its trusted
  /// certificate attached. An address that no longer passes (an `http://`
  /// address from before HTTPS-only) is listed but never used.
  List<AddressCheck> get checks => [for (final a in addresses) _check(a)];

  AddressCheck _check(String text) {
    final check = ServerAddress.parse(text);
    final address = check.address;
    if (address == null) return check;
    return AddressCheck.ok(address.withPin(pins[text]));
  }

  ConnectionSettings copyWith({
    List<String>? addresses,
    Map<String, String>? pins,
    String? Function()? lastWorkingAddress,
    String? Function()? familyId,
    String? Function()? familyName,
  }) => ConnectionSettings(
    addresses: addresses ?? this.addresses,
    pins: pins ?? this.pins,
    lastWorkingAddress: lastWorkingAddress != null
        ? lastWorkingAddress()
        : this.lastWorkingAddress,
    familyId: familyId != null ? familyId() : this.familyId,
    familyName: familyName != null ? familyName() : this.familyName,
  );
}

/// Keeps the server addresses and the family in the encrypted database
/// (plan 5.4) and the API key (or a login's tokens) in the phone's secure
/// storage (Android Keystore).
///
/// M1 kept everything in secure storage. [load] imports those old entries once
/// (so updating the app keeps the addresses) and then deletes them.
class ConnectionRepository {
  ConnectionRepository(this._store, this._settings, {SafeLogger? logger})
    : _log = logger ?? SafeLogger.instance;

  final SecretStore _store;
  final SettingsRepository _settings;
  final SafeLogger _log;

  // Keys in the `settings` table.
  static const _kAddresses = 'server_addresses';
  static const _kPins = 'server_certificates';

  /// The old "allow unencrypted" switch. No longer read; deleted on save.
  static const _kAllowUnencrypted = 'allow_unencrypted';
  static const _kLastWorking = 'last_working_address';
  static const _kFamilyId = 'family_id';
  static const _kFamilyName = 'family_name';

  // Entries in secure storage.
  static const _kApiKey = 'api_key';

  // Email and password login (issue #15): the refresh token the server gave,
  // and the random id this installation uses as its device id. The password and
  // the email are never stored.
  static const _kRefreshToken = 'login_refresh_token';
  static const _kDeviceId = 'device_id';

  // Where M1 kept the non-secret settings (secure storage). Read once, then
  // deleted.
  static const _legacySettings = 'server_settings';
  static const _legacyFamily = 'family';

  /// Throws [SecretStoreException] if the secure storage cannot be read, and
  /// `DatabaseOpenException` if the database cannot be opened.
  Future<ConnectionSettings> load() async {
    await _importLegacy();
    final values = await _settings.getAll();
    List<String> addresses = const [];
    try {
      final decoded = jsonDecode(values[_kAddresses] ?? '[]');
      if (decoded is List) {
        addresses = [
          for (final a in decoded)
            if (a is String) a,
        ];
      }
    } on FormatException {
      // A damaged entry counts as empty; it is replaced when the user saves.
    }
    final pins = <String, String>{};
    try {
      final decoded = jsonDecode(values[_kPins] ?? '{}');
      if (decoded is Map) {
        for (final entry in decoded.entries) {
          final pin = ServerAddress.normalisePin(
            entry.value is String ? entry.value as String : null,
          );
          if (entry.key is String && pin != null) pins[entry.key] = pin;
        }
      }
    } on FormatException {
      // Damaged: no certificate is trusted. The app asks again, it never
      // trusts more than before.
    }
    return ConnectionSettings(
      addresses: addresses,
      pins: pins,
      lastWorkingAddress: values[_kLastWorking],
      familyId: values[_kFamilyId],
      familyName: values[_kFamilyName],
    );
  }

  /// Pins of addresses no longer in the list are dropped, so adding the same
  /// address again asks again.
  Future<void> saveSettings(ConnectionSettings s) => _settings.setAll({
    _kAddresses: jsonEncode(s.addresses),
    _kPins: jsonEncode({
      for (final entry in s.pins.entries)
        if (s.addresses.contains(entry.key)) entry.key: entry.value,
    }),
    _kAllowUnencrypted: null,
    _kLastWorking: s.lastWorkingAddress,
  });

  Future<bool> hasKey() async => (await _store.read(_kApiKey)) != null;

  Future<String?> readApiKey() => _store.read(_kApiKey);

  /// Stores the key together with the family it belongs to. The family is
  /// written first, so a failure in between never leaves a key whose family
  /// is unknown. [refreshToken] is only for a login's access token; storing
  /// anything else removes an old refresh token.
  Future<void> saveKey({
    required String apiKey,
    required String familyId,
    required String familyName,
    String? refreshToken,
  }) async {
    await saveFamily(familyId, familyName);
    await _store.write(_kApiKey, apiKey);
    if (refreshToken != null) {
      await _store.write(_kRefreshToken, refreshToken);
    } else {
      await _store.delete(_kRefreshToken);
    }
  }

  Future<String?> readRefreshToken() => _store.read(_kRefreshToken);

  /// Stores the pair a refresh returned. The new refresh token goes first: the
  /// server ended the old pair, and a refresh token is the only way back in.
  Future<void> saveRefreshedLogin({
    required String credential,
    required String? refreshToken,
  }) async {
    if (refreshToken != null) {
      await _store.write(_kRefreshToken, refreshToken);
    }
    await _store.write(_kApiKey, credential);
  }

  /// A random id, made once per installation, that Sure keeps its login of
  /// this phone under. Not a secret and not the phone's own id.
  Future<String> deviceId() async {
    final existing = await _store.read(_kDeviceId);
    if (existing != null && existing.isNotEmpty) return existing;
    final created = const Uuid().v4();
    await _store.write(_kDeviceId, created);
    return created;
  }

  Future<void> saveFamily(String familyId, String familyName) =>
      _settings.setAll({_kFamilyId: familyId, _kFamilyName: familyName});

  /// Removes only the key. The family id stays, so entering a key of another
  /// family later is noticed.
  Future<void> removeKey() async {
    await _store.delete(_kApiKey);
    await _store.delete(_kRefreshToken);
  }

  /// Copies the M1 entries into the database (never over something already
  /// there), then deletes them from secure storage. Safe to repeat: if it is
  /// interrupted, the old entries are still there for the next start.
  Future<void> _importLegacy() async {
    final legacySettings = await _store.read(_legacySettings);
    final legacyFamily = await _store.read(_legacyFamily);
    if (legacySettings == null && legacyFamily == null) return;

    final old = _decode(legacySettings);
    final oldFamily = _decode(legacyFamily);
    final existing = await _settings.getAll();
    final toWrite = <String, String?>{};
    void keep(String key, String? value) {
      if (value != null && !existing.containsKey(key)) toWrite[key] = value;
    }

    final addresses = old['addresses'];
    if (addresses is List) {
      keep(
        _kAddresses,
        jsonEncode([
          for (final a in addresses)
            if (a is String) a,
        ]),
      );
    }
    keep(_kLastWorking, old['lastWorking'] as String?);
    keep(_kFamilyId, oldFamily['id'] as String?);
    keep(_kFamilyName, oldFamily['name'] as String?);

    if (toWrite.isNotEmpty) await _settings.setAll(toWrite);
    await _store.delete(_legacySettings);
    await _store.delete(_legacyFamily);
    _log.log(LogEvent.legacySettingsImported, count: toWrite.length);
  }

  Map<String, dynamic> _decode(String? text) {
    if (text == null) return const {};
    try {
      final value = jsonDecode(text);
      return value is Map<String, dynamic> ? value : const {};
    } on FormatException {
      return const {};
    }
  }
}

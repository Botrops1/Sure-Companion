import 'dart:convert';

import '../../domain/server_address.dart';
import '../../security/secret_store.dart';

/// Connection settings that are not secret keys. Never contains the API key.
class ConnectionSettings {
  const ConnectionSettings({
    this.addresses = const [],
    this.allowUnencrypted = false,
    this.lastWorkingAddress,
    this.familyId,
    this.familyName,
  });

  /// Up to [ServerAddress.maxAddresses] normalised addresses, in the user's
  /// order. Kept as text; every use goes through [ServerAddress.parse].
  final List<String> addresses;

  /// "Allow unencrypted connection on my home network" (plan 9.2).
  final bool allowUnencrypted;

  /// Tried first at the next start (plan 9.1).
  final String? lastWorkingAddress;

  /// Set when a key was accepted. Used to notice a wrong address (plan 6.2).
  final String? familyId;
  final String? familyName;

  /// Each stored address checked against the rule with the current opt-in.
  /// An address that no longer passes (opt-in switched off) is listed but
  /// never used.
  List<AddressCheck> get checks => [
    for (final a in addresses)
      ServerAddress.parse(a, allowUnencrypted: allowUnencrypted),
  ];

  ConnectionSettings copyWith({
    List<String>? addresses,
    bool? allowUnencrypted,
    String? Function()? lastWorkingAddress,
    String? Function()? familyId,
    String? Function()? familyName,
  }) => ConnectionSettings(
    addresses: addresses ?? this.addresses,
    allowUnencrypted: allowUnencrypted ?? this.allowUnencrypted,
    lastWorkingAddress: lastWorkingAddress != null
        ? lastWorkingAddress()
        : this.lastWorkingAddress,
    familyId: familyId != null ? familyId() : this.familyId,
    familyName: familyName != null ? familyName() : this.familyName,
  );
}

/// Keeps the server addresses and the API key in the phone's secure storage.
///
/// Plan 5.4 puts settings in the encrypted database. That database arrives in
/// M2; until then (and so that the app opens offline without asking again) M1
/// uses secure storage, which is encrypted by the Android Keystore too.
class ConnectionRepository {
  ConnectionRepository(this._store);

  final SecretStore _store;

  static const _kSettings = 'server_settings';
  static const _kFamily = 'family';
  static const _kApiKey = 'api_key';

  /// Throws [SecretStoreException] if the storage cannot be read. A damaged
  /// entry is treated as empty; it is only replaced when the user saves again.
  Future<ConnectionSettings> load() async {
    final settings = _decode(await _store.read(_kSettings));
    final family = _decode(await _store.read(_kFamily));
    return ConnectionSettings(
      addresses: [
        for (final a in (settings['addresses'] as List? ?? const []))
          if (a is String) a,
      ],
      allowUnencrypted: settings['allowUnencrypted'] == true,
      lastWorkingAddress: settings['lastWorking'] as String?,
      familyId: family['id'] as String?,
      familyName: family['name'] as String?,
    );
  }

  Future<void> saveSettings(ConnectionSettings s) => _store.write(
    _kSettings,
    jsonEncode({
      'addresses': s.addresses,
      'allowUnencrypted': s.allowUnencrypted,
      'lastWorking': s.lastWorkingAddress,
    }),
  );

  Future<bool> hasKey() async => (await _store.read(_kApiKey)) != null;

  Future<String?> readApiKey() => _store.read(_kApiKey);

  /// Stores the key together with the family it belongs to. The family is
  /// written first, so a failure in between never leaves a key whose family
  /// is unknown.
  Future<void> saveKey({
    required String apiKey,
    required String familyId,
    required String familyName,
  }) async {
    await saveFamily(familyId, familyName);
    await _store.write(_kApiKey, apiKey);
  }

  Future<void> saveFamily(String familyId, String familyName) => _store.write(
    _kFamily,
    jsonEncode({'id': familyId, 'name': familyName}),
  );

  /// Removes only the key. The family id stays, so entering a key of another
  /// family later is noticed.
  Future<void> removeKey() => _store.delete(_kApiKey);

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

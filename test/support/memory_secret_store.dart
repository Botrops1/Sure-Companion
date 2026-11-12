import 'package:sure_companion/security/secret_store.dart';

/// In-memory stand-in for the phone's secure storage.
class MemorySecretStore implements SecretStore {
  MemorySecretStore([Map<String, String>? initial]) : values = {...?initial};

  final Map<String, String> values;

  /// Set to true to make every call fail like a broken Keystore.
  bool failing = false;

  void _check() {
    if (failing) throw const SecretStoreException();
  }

  @override
  Future<String?> read(String key) async {
    _check();
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    _check();
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _check();
    values.remove(key);
  }
}

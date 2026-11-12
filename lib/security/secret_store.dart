import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Thrown when the phone's secure storage cannot be read or written.
/// Carries no message on purpose: platform messages can contain key names.
class SecretStoreException implements Exception {
  const SecretStoreException();

  @override
  String toString() => 'SecretStoreException';
}

/// Small interface over the phone's secure storage (Android Keystore).
/// Tests use an in-memory fake (test/support/memory_secret_store.dart).
abstract class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecretStore implements SecretStore {
  FlutterSecretStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          // The plugin's default is to WIPE everything when the Keystore
          // reports an error. The database key will live here from M2 on, and
          // wiping it would make waiting entries unreadable. So errors must
          // surface instead.
          const FlutterSecureStorage(
            aOptions: AndroidOptions(resetOnError: false),
          );

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      throw const SecretStoreException();
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (_) {
      throw const SecretStoreException();
    }
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (_) {
      throw const SecretStoreException();
    }
  }
}

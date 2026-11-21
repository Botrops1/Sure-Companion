// Written for this app. Not copied from Sure's mobile/ folder.
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

import '../domain/server_address.dart';

/// The SHA-256 fingerprint of a certificate (its DER bytes), written like
/// `openssl x509 -noout -fingerprint -sha256` writes it: `AB:CD:…`.
String certificateFingerprint(List<int> der) =>
    ServerAddress.normalisePin(sha256.convert(der).toString())!;

/// A connection for one health check (`/up`), which also tells which server
/// certificate was refused, if one was.
class ProbeConnection {
  ProbeConnection(this.client, this._refused, this._close);

  final http.Client client;
  final String? Function() _refused;
  final void Function() _close;

  /// Fingerprint of the certificate the server showed and the app refused.
  /// `null` when no certificate was refused (it was trusted, or the server
  /// did not answer at all).
  String? get refusedCertificate => _refused();

  void close() => _close();
}

/// Makes the HTTP connections to the server. Decides which certificate a
/// connection trusts (plan 9.2):
/// - an address with a pin trusts **only** the certificate with exactly that
///   fingerprint (the phone's certificate authorities are not used at all);
/// - an address without a pin trusts the phone's usual certificate authorities.
abstract interface class ServerTransport {
  /// For ordinary requests. The same client is reused for the same address.
  http.Client clientFor(ServerAddress address);

  /// A fresh connection for one health check. Close it after use.
  ProbeConnection openProbe(ServerAddress address);
}

/// The real connections, with `dart:io`.
class IoServerTransport implements ServerTransport {
  IoServerTransport({this.connectionTimeout = const Duration(seconds: 5)});

  /// Connect timeout (plan 6.3).
  final Duration connectionTimeout;

  /// One client per address text, with the pin it was made for.
  final Map<String, (ServerAddress, http.Client)> _clients = {};

  @override
  http.Client clientFor(ServerAddress address) {
    final existing = _clients[address.text];
    if (existing != null && existing.$1 == address) return existing.$2;
    // A new pin (or none any more): the old connection is closed for good.
    existing?.$2.close();
    final client = IOClient(_httpClient(address));
    _clients[address.text] = (address, client);
    return client;
  }

  @override
  ProbeConnection openProbe(ServerAddress address) {
    String? refused;
    final client = IOClient(
      _httpClient(address, onRefused: (fingerprint) => refused = fingerprint),
    );
    return ProbeConnection(client, () => refused, client.close);
  }

  HttpClient _httpClient(
    ServerAddress address, {
    void Function(String fingerprint)? onRefused,
  }) {
    final pin = address.pin;
    // With a pin, no certificate authority is trusted, so every certificate
    // reaches the check below and only the remembered one passes.
    final client = pin == null
        ? HttpClient()
        : HttpClient(context: SecurityContext(withTrustedRoots: false));
    client.connectionTimeout = connectionTimeout;
    // Called only for a certificate the context did not already trust, so for
    // an address without a pin it only ever refuses.
    client.badCertificateCallback = (certificate, host, port) {
      final fingerprint = certificateFingerprint(certificate.der);
      final trusted =
          pin != null &&
          fingerprint == pin &&
          host == address.host &&
          port == address.port;
      if (!trusted) onRefused?.call(fingerprint);
      return trusted;
    };
    return client;
  }
}

/// One fixed client for every address, for tests with fake HTTP. Never
/// reports a refused certificate.
class FixedClientTransport implements ServerTransport {
  FixedClientTransport(this.client);

  final http.Client client;

  @override
  http.Client clientFor(ServerAddress address) => client;

  @override
  ProbeConnection openProbe(ServerAddress address) =>
      ProbeConnection(client, () => null, () {});
}

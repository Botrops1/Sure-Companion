/// Server addresses and the HTTPS-only rule (plan section 9.2).
///
/// A [ServerAddress] can only be created through [ServerAddress.parse], which
/// applies the rule. The API client accepts nothing else, so the API key can
/// never be sent to an address that did not pass the rule.
library;

/// Why an address was refused. The UI turns each one into a plain sentence.
enum AddressRejection {
  empty,
  invalidUrl,
  unsupportedScheme,
  credentialsInUrl,
  queryOrFragment,

  /// `http://`: unencrypted connections are not supported (plan 9.2).
  httpNotSupported,

  /// Reasons that belong to the list, not to the text. Set by the controller.
  duplicate,
  tooMany,
}

/// Result of [ServerAddress.parse]: exactly one of the two fields is set.
class AddressCheck {
  const AddressCheck._(this.address, this.rejection);
  const AddressCheck.ok(ServerAddress address) : this._(address, null);
  const AddressCheck.rejected(AddressRejection rejection)
    : this._(null, rejection);

  final ServerAddress? address;
  final AddressRejection? rejection;

  bool get isOk => address != null;
}

/// How an address is described to the user on the home screen.
enum AddressKind {
  /// The app trusts the server's own certificate by its fingerprint (the home
  /// server, plan 9.2).
  ownCertificate,

  /// A certificate the phone already trusts (a public certificate authority).
  secure,
}

class ServerAddress {
  const ServerAddress._(this._uri, [this.pin]);

  final Uri _uri;

  /// The SHA-256 fingerprint of the server certificate the user trusted for
  /// this address, as [normalisePin] writes it. When set, the connection
  /// trusts exactly this certificate and nothing else (plan 9.2). `null`: the
  /// phone's usual certificate authorities.
  final String? pin;

  /// Longest list of addresses the settings keep (plan section 9.1).
  static const int maxAddresses = 3;

  /// Checks [input] against the rule and normalises it (scheme and host in
  /// lower case, no trailing slash). Typing no scheme means `https://`.
  ///
  /// The rule: only `https://`. Plain `http://` would send the key and the
  /// amounts readable over the Wi-Fi, so it is refused (plan 9.2).
  static AddressCheck parse(String input) {
    var text = input.trim();
    if (text.isEmpty) {
      return const AddressCheck.rejected(AddressRejection.empty);
    }
    if (!text.contains('://')) {
      text = 'https://$text';
    }

    final uri = Uri.tryParse(text);
    if (uri == null || uri.host.isEmpty) {
      return const AddressCheck.rejected(AddressRejection.invalidUrl);
    }
    final scheme = uri.scheme.toLowerCase();
    if (scheme != 'http' && scheme != 'https') {
      return const AddressCheck.rejected(AddressRejection.unsupportedScheme);
    }
    // "http://192.168.1.20@evil.example" has the host evil.example. Refuse the
    // whole form instead of trying to be clever.
    if (uri.userInfo.isNotEmpty) {
      return const AddressCheck.rejected(AddressRejection.credentialsInUrl);
    }
    if (uri.hasQuery || uri.hasFragment) {
      return const AddressCheck.rejected(AddressRejection.queryOrFragment);
    }

    final host = uri.host.toLowerCase();
    // Dart quietly percent-encodes odd characters in a host ("a b" becomes
    // "a%20b") instead of refusing them, so check the characters ourselves.
    if (!_looksLikeHost(host)) {
      return const AddressCheck.rejected(AddressRejection.invalidUrl);
    }
    if (scheme == 'http') {
      return const AddressCheck.rejected(AddressRejection.httpNotSupported);
    }

    var path = uri.path;
    while (path.endsWith('/')) {
      path = path.substring(0, path.length - 1);
    }
    final normalised = Uri(
      scheme: scheme,
      host: host,
      port: uri.hasPort ? uri.port : null,
      path: path,
    );
    return AddressCheck.ok(ServerAddress._(normalised));
  }

  /// The same address, trusting only the certificate with [fingerprint]
  /// (`null`: the usual certificate authorities again). A fingerprint that is
  /// not a SHA-256 fingerprint counts as none.
  ServerAddress withPin(String? fingerprint) =>
      ServerAddress._(_uri, normalisePin(fingerprint));

  /// Normalised text, for storing and showing. Never contains the pin.
  String get text => _uri.toString();

  /// The host as the connection sees it, and the port (443 when none typed).
  String get host => _uri.host;
  int get port => _uri.port;

  AddressKind get kind =>
      pin != null ? AddressKind.ownCertificate : AddressKind.secure;

  /// A SHA-256 fingerprint as `AB:CD:…` (32 pairs, upper case), the way
  /// `openssl x509 -fingerprint -sha256` prints it. Accepts lower case and no
  /// colons. `null` for anything else.
  static String? normalisePin(String? fingerprint) {
    if (fingerprint == null) return null;
    final hex = fingerprint.replaceAll(':', '').toUpperCase();
    if (!RegExp(r'^[0-9A-F]{64}$').hasMatch(hex)) return null;
    return [for (var i = 0; i < 64; i += 2) hex.substring(i, i + 2)].join(':');
  }

  /// The full URL for a path below the server root, for example `/up` or
  /// `/api/v1/family_settings`.
  /// [query] values are texts, or lists of texts for a repeated key such as
  /// `account_ids[]`.
  Uri resolve(String path, {Map<String, Object>? query}) {
    assert(path.startsWith('/'));
    return _uri.replace(
      path: '${_uri.path}$path',
      queryParameters: query == null || query.isEmpty ? null : query,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ServerAddress && other._uri == _uri && other.pin == pin;

  @override
  int get hashCode => Object.hash(_uri, pin);

  // Never print the address by accident: it is private (CLAUDE.md).
  @override
  String toString() => 'ServerAddress(<hidden>)';

  /// Letters, digits, hyphens and dots (no empty labels), or an IPv6 literal.
  static bool _looksLikeHost(String host) {
    if (host.contains(':')) return RegExp(r'^[0-9a-f:.]+$').hasMatch(host);
    return RegExp(r'^([a-z0-9-]+\.)*[a-z0-9-]+$').hasMatch(host);
  }
}

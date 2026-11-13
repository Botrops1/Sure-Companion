/// Server addresses and the HTTPS / private-HTTP rule (plan section 9.2).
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

  /// `http://` with a host that is not a home-network address.
  httpNeedsPrivateAddress,

  /// `http://` with a home-network address, but the opt-in is switched off.
  httpNotAllowed,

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
enum AddressKind { tailscale, homeNetwork, secure }

class ServerAddress {
  const ServerAddress._(this._uri);

  final Uri _uri;

  /// Longest list of addresses the settings keep (plan section 9.1).
  static const int maxAddresses = 3;

  /// Checks [input] against the rule and normalises it (scheme and host in
  /// lower case, no trailing slash). Typing no scheme means `https://`.
  ///
  /// The rule: `https://` is always fine. `http://` is only accepted for a
  /// private address **and** when [allowUnencrypted] (the opt-in) is on.
  static AddressCheck parse(String input, {required bool allowUnencrypted}) {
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
      if (!isPrivateHost(host)) {
        return const AddressCheck.rejected(
          AddressRejection.httpNeedsPrivateAddress,
        );
      }
      if (!allowUnencrypted) {
        return const AddressCheck.rejected(AddressRejection.httpNotAllowed);
      }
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

  /// Normalised text, for storing and showing.
  String get text => _uri.toString();

  bool get isHttps => _uri.scheme == 'https';

  AddressKind get kind {
    if (_uri.host.endsWith('.ts.net')) return AddressKind.tailscale;
    if (!isHttps) return AddressKind.homeNetwork;
    return AddressKind.secure;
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
      other is ServerAddress && other._uri == _uri;

  @override
  int get hashCode => _uri.hashCode;

  // Never print the address by accident: it is private (CLAUDE.md).
  @override
  String toString() => 'ServerAddress(<hidden>)';

  /// Home-network hosts that may use plain `http://` (plan 9.2):
  /// `10.*`, `172.16–31.*`, `192.168.*`, `100.64–127.*`, `*.local`,
  /// `*.home.arpa`.
  ///
  /// Only the canonical dotted form of an IPv4 address counts. Shortcuts such
  /// as `0xC0A80001`, `3232235777` or `010.0.0.1` are refused, because some
  /// systems read them differently from what the user sees. IPv6 is refused.
  static bool isPrivateHost(String host) {
    final ip = _parseIpv4(host);
    if (ip != null) {
      final a = ip[0];
      final b = ip[1];
      return a == 10 ||
          (a == 172 && b >= 16 && b <= 31) ||
          (a == 192 && b == 168) ||
          (a == 100 && b >= 64 && b <= 127);
    }
    return _hasLabelBefore(host, '.local') ||
        _hasLabelBefore(host, '.home.arpa');
  }

  /// Letters, digits, hyphens and dots (no empty labels), or an IPv6 literal.
  static bool _looksLikeHost(String host) {
    if (host.contains(':')) return RegExp(r'^[0-9a-f:.]+$').hasMatch(host);
    return RegExp(r'^([a-z0-9-]+\.)*[a-z0-9-]+$').hasMatch(host);
  }

  static bool _hasLabelBefore(String host, String suffix) =>
      host.length > suffix.length && host.endsWith(suffix);

  static List<int>? _parseIpv4(String host) {
    final parts = host.split('.');
    if (parts.length != 4) return null;
    final result = <int>[];
    for (final part in parts) {
      if (!RegExp(r'^(0|[1-9][0-9]{0,2})$').hasMatch(part)) return null;
      final value = int.parse(part);
      if (value > 255) return null;
      result.add(value);
    }
    return result;
  }
}

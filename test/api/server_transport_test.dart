// The real TLS path of the app (plan 9.2): a local HTTPS server with
// certificates made by `openssl` for this test run (invented, thrown away),
// and the app's own IoServerTransport. Needs the `openssl` command, which the
// sandbox and the GitHub runners have.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/api/api_result.dart';
import 'package:sure_companion/api/server_transport.dart';
import 'package:sure_companion/api/sure_api_client.dart';
import 'package:sure_companion/domain/server_address.dart';
import 'package:sure_companion/security/safe_logger.dart';

/// A certificate made by openssl, and what openssl says its fingerprint is.
class _Cert {
  _Cert(this.certPath, this.keyPath, this.fingerprint);
  final String certPath;
  final String keyPath;
  final String fingerprint;
}

Future<String> _openssl(List<String> args) async {
  final result = await Process.run('openssl', args);
  if (result.exitCode != 0) {
    fail('openssl ${args.first} failed: ${result.stderr}');
  }
  return '${result.stdout}';
}

Future<String> _fingerprint(String certPath) async {
  final out = await _openssl([
    'x509', '-in', certPath, '-noout', '-fingerprint', '-sha256', //
  ]);
  return out.trim().split('=').last;
}

/// The command from docs/lan-https-setup.md step 2.
Future<_Cert> _selfSigned(Directory dir, String name, String ip) async {
  final cert = '${dir.path}/$name-cert.pem';
  final key = '${dir.path}/$name-key.pem';
  await _openssl([
    'req', '-x509', '-newkey', 'ec', '-pkeyopt', 'ec_paramgen_curve:prime256v1',
    '-sha256', '-days', '2', '-nodes', '-keyout', key, '-out', cert,
    '-subj', '/CN=Sure LAN', '-addext', 'subjectAltName=IP:$ip',
    '-addext', 'basicConstraints=critical,CA:FALSE',
    '-addext', 'extendedKeyUsage=serverAuth', //
  ]);
  return _Cert(cert, key, await _fingerprint(cert));
}

/// A certificate signed by a made-up authority; the server sends both (a
/// chain). Returns the leaf; its file holds leaf + authority.
Future<_Cert> _chain(Directory dir) async {
  final d = dir.path;
  await _openssl([
    'req', '-x509', '-newkey', 'ec', '-pkeyopt', 'ec_paramgen_curve:prime256v1',
    '-nodes', '-days', '2', '-keyout', '$d/ca-key.pem', '-out', '$d/ca.pem',
    '-subj', '/CN=Test CA', '-addext', 'basicConstraints=critical,CA:TRUE', //
  ]);
  await _openssl([
    'req', '-newkey', 'ec', '-pkeyopt', 'ec_paramgen_curve:prime256v1',
    '-nodes', '-keyout', '$d/leaf-key.pem', '-out', '$d/leaf.csr',
    '-subj', '/CN=leaf', //
  ]);
  File('$d/ext.cnf').writeAsStringSync('subjectAltName=IP:127.0.0.1\n');
  await _openssl([
    'x509', '-req', '-in', '$d/leaf.csr', '-CA', '$d/ca.pem', '-CAkey',
    '$d/ca-key.pem', '-CAcreateserial', '-days', '2', '-out', '$d/leaf.pem',
    '-extfile', '$d/ext.cnf', //
  ]);
  final leafFingerprint = await _fingerprint('$d/leaf.pem');
  File('$d/chain.pem').writeAsStringSync(
    File('$d/leaf.pem').readAsStringSync() +
        File('$d/ca.pem').readAsStringSync(),
  );
  return _Cert('$d/chain.pem', '$d/leaf-key.pem', leafFingerprint);
}

/// An HTTPS server on 127.0.0.1 that answers `/up` and counts what reached
/// it, with the API key header of each request.
class _Server {
  _Server._(this._server);
  final HttpServer _server;
  final List<String?> keysSeen = [];

  static Future<_Server> start(_Cert cert) async {
    final context = SecurityContext()
      ..useCertificateChain(cert.certPath)
      ..usePrivateKey(cert.keyPath);
    final server = _Server._(
      await HttpServer.bindSecure(InternetAddress.loopbackIPv4, 0, context),
    );
    server._server.listen((request) {
      server.keysSeen.add(request.headers.value('X-Api-Key'));
      request.response.statusCode = request.uri.path == '/up' ? 200 : 401;
      request.response.close();
    });
    return server;
  }

  ServerAddress address({String? pin}) =>
      ServerAddress.parse('https://127.0.0.1:${_server.port}').address!
          .withPin(pin);

  Future<void> close() => _server.close(force: true);
}

void main() {
  late Directory dir;
  late _Cert home;
  late _Cert other;
  late _Cert wrongIp;
  late _Cert chain;
  late SureApiClient client;

  setUpAll(() async {
    dir = Directory.systemTemp.createTempSync('tls-test');
    home = await _selfSigned(dir, 'home', '127.0.0.1');
    other = await _selfSigned(dir, 'other', '127.0.0.1');
    wrongIp = await _selfSigned(dir, 'wrong-ip', '192.168.1.20');
    chain = await _chain(dir);
  });
  tearDownAll(() => dir.deleteSync(recursive: true));

  setUp(() {
    client = SureApiClient(
      transport: IoServerTransport(),
      logger: SafeLogger(),
    );
  });

  test('the fingerprint is written exactly like openssl writes it', () {
    final pem = File(home.certPath).readAsStringSync();
    expect(home.fingerprint, ServerAddress.normalisePin(home.fingerprint));
    final body = pem
        .split('\n')
        .where((l) => l.isNotEmpty && !l.startsWith('-----'))
        .join();
    expect(certificateFingerprint(base64Decode(body)), home.fingerprint);
  });

  test('no pin: the own certificate is refused, with its fingerprint, '
      'and nothing reaches the server', () async {
    final server = await _Server.start(home);
    addTearDown(server.close);
    final result = await client.probe(server.address());
    expect(result.outcome, ProbeOutcome.untrustedCertificate);
    expect(result.fingerprint, home.fingerprint);
    expect(server.keysSeen, isEmpty);
  });

  test('pinned: reachable, and the key arrives', () async {
    final server = await _Server.start(home);
    addTearDown(server.close);
    final address = server.address(pin: home.fingerprint);
    expect((await client.probe(address)).isReachable, isTrue);
    final result = await client.fetchFamilySettings(address, 'test-key');
    expect((result as ApiErr).failure.kind, ApiFailureKind.unauthorized);
    expect(server.keysSeen, [null, 'test-key'], reason: '/up has no key');
  });

  test(
    'another certificate than the pinned one: refused, no key sent',
    () async {
      final server = await _Server.start(other);
      addTearDown(server.close);
      final address = server.address(pin: home.fingerprint);
      final probe = await client.probe(address);
      expect(probe.outcome, ProbeOutcome.untrustedCertificate);
      expect(probe.fingerprint, other.fingerprint);
      final result = await client.fetchFamilySettings(address, 'test-key');
      expect((result as ApiErr).failure.kind, ApiFailureKind.network);
      expect(server.keysSeen, isEmpty);
    },
  );

  test('the pin decides, not the address written in the certificate', () async {
    // Made for 192.168.1.20, served on 127.0.0.1: trusted by its pin.
    final server = await _Server.start(wrongIp);
    addTearDown(server.close);
    final result = await client.probe(server.address(pin: wrongIp.fingerprint));
    expect(result.isReachable, isTrue);
  });

  test('a server sending a chain: the pin is the server certificate', () async {
    final server = await _Server.start(chain);
    addTearDown(server.close);
    final unpinned = await client.probe(server.address());
    expect(unpinned.fingerprint, chain.fingerprint, reason: 'the leaf');
    expect(
      (await client.probe(server.address(pin: chain.fingerprint))).isReachable,
      isTrue,
    );
  });

  test('one client per address; a new pin replaces it', () {
    final transport = IoServerTransport();
    final plain = ServerAddress.parse('https://192.168.1.20').address!;
    final pinned = plain.withPin(home.fingerprint);
    final first = transport.clientFor(plain);
    expect(transport.clientFor(plain), same(first));
    final second = transport.clientFor(pinned);
    expect(second, isNot(same(first)));
    expect(transport.clientFor(pinned), same(second));
  });

  test('nothing listening: unreachable, not a certificate problem', () async {
    final server = await _Server.start(home);
    final address = server.address();
    await server.close();
    final result = await client.probe(address);
    expect(result.outcome, ProbeOutcome.unreachable);
    expect(result.fingerprint, isNull);
  });
}

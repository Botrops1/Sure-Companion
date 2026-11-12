import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/server_address.dart';

AddressCheck parse(String text, {bool allowHttp = false}) =>
    ServerAddress.parse(text, allowUnencrypted: allowHttp);

void main() {
  group('https', () {
    test('is always accepted, and normalised', () {
      final check = parse('  HTTPS://Sure.Example.TS.NET/  ');
      expect(check.address!.text, 'https://sure.example.ts.net');
      expect(check.address!.isHttps, isTrue);
    });

    test('a public https address is fine', () {
      expect(
        parse('https://finance.example.org:8443/sure/').address!.text,
        'https://finance.example.org:8443/sure',
      );
    });

    test('no scheme means https', () {
      expect(
        parse('sure.example.ts.net').address!.text,
        'https://sure.example.ts.net',
      );
    });
  });

  group('http needs a home-network address AND the opt-in', () {
    test('public host: refused, even with the opt-in on', () {
      for (final allow in [false, true]) {
        expect(
          parse('http://finance.example.org', allowHttp: allow).rejection,
          AddressRejection.httpNeedsPrivateAddress,
        );
        expect(
          parse('http://8.8.8.8:3000', allowHttp: allow).rejection,
          AddressRejection.httpNeedsPrivateAddress,
        );
      }
    });

    test('private host without the opt-in: refused with its own reason', () {
      expect(
        parse('http://192.168.1.20:3000').rejection,
        AddressRejection.httpNotAllowed,
      );
    });

    test('private host with the opt-in: accepted', () {
      final check = parse('http://192.168.1.20:3000/', allowHttp: true);
      expect(check.address!.text, 'http://192.168.1.20:3000');
      expect(check.address!.isHttps, isFalse);
    });

    test('every private range from plan 9.2, and only those', () {
      const accepted = [
        '10.0.0.1',
        '10.255.255.254',
        '172.16.0.1',
        '172.31.255.1',
        '192.168.0.1',
        '192.168.255.255',
        '100.64.0.1',
        '100.127.255.255',
        'printer.local',
        'nas.home.arpa',
        'a.b.local',
      ];
      const refused = [
        '172.15.0.1',
        '172.32.0.1',
        '192.167.1.1',
        '192.169.1.1',
        '100.63.255.255',
        '100.128.0.1',
        '11.0.0.1',
        '9.255.255.255',
        '127.0.0.1',
        '169.254.1.1',
        '0.0.0.0',
        'localhost',
        'local',
        '.local',
        'home.arpa',
        'evil.example',
      ];
      for (final host in accepted) {
        expect(
          parse('http://$host', allowHttp: true).isOk,
          isTrue,
          reason: host,
        );
      }
      for (final host in refused) {
        expect(
          parse('http://$host', allowHttp: true).isOk,
          isFalse,
          reason: host,
        );
      }
    });

    test('look-alike hosts are not private', () {
      for (final host in [
        '192.168.1.20.evil.example',
        '10.0.0.1.nip.example',
        'evil.example.local.com',
        'foo.local.',
      ]) {
        expect(
          parse('http://$host', allowHttp: true).isOk,
          isFalse,
          reason: host,
        );
      }
    });

    test('odd IPv4 spellings and IPv6 are not treated as private', () {
      for (final host in [
        '0xC0A80001', // 192.168.0.1 in hex
        '3232235777', // 192.168.1.1 as one number
        '010.0.0.1', // leading zero, may be read as octal
        '192.168.001.1',
        '192.168.1', // three parts
        '192.168.1.256',
        '[::1]',
        '[fd00::1]',
      ]) {
        expect(
          parse('http://$host', allowHttp: true).isOk,
          isFalse,
          reason: host,
        );
      }
    });

    test('user info cannot hide the real host', () {
      expect(
        parse('http://192.168.1.20@evil.example', allowHttp: true).rejection,
        AddressRejection.credentialsInUrl,
      );
      expect(
        parse('https://user:pw@sure.example.ts.net').rejection,
        AddressRejection.credentialsInUrl,
      );
    });
  });

  group('other refusals', () {
    test('empty and blank', () {
      expect(parse('').rejection, AddressRejection.empty);
      expect(parse('   ').rejection, AddressRejection.empty);
    });

    test('other schemes', () {
      expect(
        parse('ftp://sure.example.org').rejection,
        AddressRejection.unsupportedScheme,
      );
      expect(
        parse('file:///etc/passwd').rejection,
        isIn([AddressRejection.unsupportedScheme, AddressRejection.invalidUrl]),
      );
    });

    test('garbage', () {
      expect(parse('https://').rejection, AddressRejection.invalidUrl);
      expect(
        parse('https://exa mple.org').rejection,
        AddressRejection.invalidUrl,
      );
    });

    test('query and fragment', () {
      expect(
        parse('https://sure.example.org/?a=b').rejection,
        AddressRejection.queryOrFragment,
      );
      expect(
        parse('https://sure.example.org/#x').rejection,
        AddressRejection.queryOrFragment,
      );
    });
  });

  group('ServerAddress', () {
    test('resolve() appends a path below the server root', () {
      final root = parse('https://sure.example.org').address!;
      expect(root.resolve('/up').toString(), 'https://sure.example.org/up');
      final sub = parse('https://sure.example.org:8443/sure/').address!;
      expect(
        sub.resolve('/api/v1/family_settings').toString(),
        'https://sure.example.org:8443/sure/api/v1/family_settings',
      );
    });

    test('kind: tailscale / home network / secure', () {
      expect(
        parse('https://x.example.ts.net').address!.kind,
        AddressKind.tailscale,
      );
      expect(
        parse('http://192.168.1.2', allowHttp: true).address!.kind,
        AddressKind.homeNetwork,
      );
      expect(
        parse('https://finance.example.org').address!.kind,
        AddressKind.secure,
      );
    });

    test('toString never shows the address', () {
      final a = parse('https://secret-host.example.org').address!;
      expect('$a', isNot(contains('secret-host')));
    });
  });
}

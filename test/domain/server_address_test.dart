import 'package:flutter_test/flutter_test.dart';
import 'package:sure_companion/domain/server_address.dart';

AddressCheck parse(String text) => ServerAddress.parse(text);

const _pin =
    'D4:2B:8C:A6:3F:FD:80:A3:32:A7:91:4F:2B:65:54:EC:'
    '32:8F:2B:7C:77:E0:9C:15:DC:7D:E0:60:F7:AB:0C:F2';

void main() {
  group('https', () {
    test('is always accepted, and normalised', () {
      final check = parse('  HTTPS://Sure.Example.ORG/  ');
      expect(check.address!.text, 'https://sure.example.org');
    });

    test('a public https address is fine', () {
      expect(
        parse('https://finance.example.org:8443/sure/').address!.text,
        'https://finance.example.org:8443/sure',
      );
    });

    test('a home-network IP address is fine (plan 9.2)', () {
      final address = parse('https://192.168.1.20/').address!;
      expect(address.text, 'https://192.168.1.20');
      expect(address.host, '192.168.1.20');
      expect(address.port, 443);
    });

    test('no scheme means https', () {
      expect(parse('192.168.1.20').address!.text, 'https://192.168.1.20');
    });
  });

  group('http is refused (plan 9.2: HTTPS only)', () {
    test('any http address, home network or not', () {
      for (final text in [
        'http://192.168.1.20:3000',
        'http://10.0.0.1',
        'http://nas.home.arpa',
        'http://printer.local',
        'http://finance.example.org',
        'HTTP://192.168.1.20',
      ]) {
        expect(
          parse(text).rejection,
          AddressRejection.httpNotSupported,
          reason: text,
        );
      }
    });

    test('user info cannot hide the real host', () {
      expect(
        parse('https://192.168.1.20@evil.example').rejection,
        AddressRejection.credentialsInUrl,
      );
      expect(
        parse('https://user:pw@sure.example.org').rejection,
        AddressRejection.credentialsInUrl,
      );
    });
  });

  group('pins (trusted certificate fingerprints)', () {
    test('normalisePin accepts openssl output, lower case and no colons', () {
      expect(ServerAddress.normalisePin(_pin), _pin);
      expect(ServerAddress.normalisePin(_pin.toLowerCase()), _pin);
      expect(ServerAddress.normalisePin(_pin.replaceAll(':', '')), _pin);
    });

    test('normalisePin refuses anything that is not a SHA-256 fingerprint', () {
      for (final bad in [
        null,
        '',
        'AB:CD',
        _pin.substring(3), // one pair short
        '$_pin:00', // one pair too many
        _pin.replaceFirst('D4', 'G4'), // not hex
        'sha256 Fingerprint=$_pin', // the openssl prefix
      ]) {
        expect(ServerAddress.normalisePin(bad), isNull, reason: '$bad');
      }
    });

    test(
      'withPin sets the kind, keeps the text, and an invalid pin is none',
      () {
        final plain = parse('https://192.168.1.20').address!;
        expect(plain.pin, isNull);
        expect(plain.kind, AddressKind.secure);

        final pinned = plain.withPin(_pin.toLowerCase());
        expect(pinned.pin, _pin);
        expect(pinned.kind, AddressKind.ownCertificate);
        expect(pinned.text, plain.text);
        expect(pinned, isNot(plain));
        expect(pinned, plain.withPin(_pin));

        expect(plain.withPin('nonsense').pin, isNull);
        expect(pinned.withPin(null), plain);
      },
    );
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

    test('toString never shows the address', () {
      final a = parse('https://secret-host.example.org').address!.withPin(_pin);
      expect('$a', isNot(contains('secret-host')));
    });
  });
}

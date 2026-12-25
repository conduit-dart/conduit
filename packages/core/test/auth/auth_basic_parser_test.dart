import 'dart:convert';

import 'package:conduit_core/conduit_core.dart';
import 'package:test/test.dart';

String _basic(String s) => 'Basic ${base64Encode(utf8.encode(s))}';

void main() {
  const parser = AuthorizationBasicParser();

  group('AuthorizationBasicParser', () {
    test('parses simple username:password', () {
      final c = parser.parse(_basic('alice:s3cret'));
      expect(c.username, 'alice');
      expect(c.password, 's3cret');
    });

    test('passwords containing : are accepted (RFC 7617 §2)', () {
      // A password with a single internal colon — the previous parser
      // rejected this because it split on every colon and required
      // exactly two pieces.
      final c = parser.parse(_basic('alice:s3:cret'));
      expect(c.username, 'alice');
      expect(c.password, 's3:cret');
    });

    test('passwords containing multiple : are accepted', () {
      final c = parser.parse(_basic('alice:a:b:c:d'));
      expect(c.username, 'alice');
      expect(c.password, 'a:b:c:d');
    });

    test('empty password is accepted', () {
      final c = parser.parse(_basic('alice:'));
      expect(c.username, 'alice');
      expect(c.password, '');
    });

    test('empty username is accepted', () {
      final c = parser.parse(_basic(':s3cret'));
      expect(c.username, '');
      expect(c.password, 's3cret');
    });

    test('credentials with no colon throw malformed', () {
      expect(
        () => parser.parse(_basic('aliceonly')),
        throwsA(
          isA<AuthorizationParserException>().having(
            (e) => e.reason,
            'reason',
            AuthorizationParserExceptionReason.malformed,
          ),
        ),
      );
    });
  });

  group('Scheme matching', () {
    const basic = AuthorizationBasicParser();
    const bearer = AuthorizationBearerParser();
    Matcher malformed() => throwsA(
      isA<AuthorizationParserException>().having(
        (e) => e.reason,
        'reason',
        AuthorizationParserExceptionReason.malformed,
      ),
    );

    test('scheme must start the header', () {
      expect(() => bearer.parse('xBearer token'), malformed());
      expect(() => bearer.parse('Basic abc Bearer token'), malformed());
      expect(() => basic.parse('Bearer x Basic ${_b64('a:b')}'), malformed());
    });

    test('scheme name is case-insensitive', () {
      expect(bearer.parse('bearer token'), 'token');
      expect(bearer.parse('BEARER token'), 'token');
      expect(basic.parse('basic ${_b64('a:b')}').username, 'a');
    });

    test('bearer value is everything after the scheme, trimmed', () {
      expect(bearer.parse('Bearer tok en  '), 'tok en');
      expect(() => bearer.parse('Bearer    '), malformed());
    });

    test('Basic credentials are decoded as UTF-8', () {
      final c = basic.parse(
        'Basic ${base64.encode(utf8.encode('jos\u00e9:p\u00e4ss'))}',
      );
      expect(c.username, 'jos\u00e9');
      expect(c.password, 'p\u00e4ss');
    });

    test('non-UTF-8 Basic credentials fall back to Latin-1', () {
      final c = basic.parse('Basic ${base64.encode([0x6a, 0xe9, 0x3a, 0x70])}');
      expect(c.username, 'j\u00e9');
      expect(c.password, 'p');
    });
  });
}

String _b64(String s) => base64.encode(utf8.encode(s));

import 'package:conduit_core/conduit_core.dart';
import 'package:crypto/crypto.dart';
import 'package:test/test.dart';

void main() {
  test("Generated confidential, redirectable API client has valid values", () {
    final client = generateAPICredentialPair(
      "a",
      "b",
      redirectURI: "http://a.com",
    );
    expect(client.id, "a");
    expect(client.hashedSecret, startsWith(r"$pbkdf2-sha256$i=100000$"));
    expect(verifyPasswordHash("b", client.salt!, client.hashedSecret), isTrue);
    expect(verifyPasswordHash("c", client.salt!, client.hashedSecret), isFalse);
    expect(client.redirectURI, "http://a.com");
  });

  test(
    "Generated confidential, non-redirectable API client has valid values",
    () {
      final client = generateAPICredentialPair("a", "b");
      expect(client.id, "a");
      expect(client.hashedSecret, startsWith(r"$pbkdf2-sha256$i=100000$"));
      expect(
        verifyPasswordHash("b", client.salt!, client.hashedSecret),
        isTrue,
      );
      expect(
        verifyPasswordHash("c", client.salt!, client.hashedSecret),
        isFalse,
      );
      expect(client.redirectURI, isNull);
    },
  );

  test("Generated public API client has valid values", () {
    final client = generateAPICredentialPair("a", null);
    expect(client.id, "a");
    expect(client.hashedSecret, isNull);
    expect(client.salt, isNull);
    expect(client.redirectURI, isNull);
  });

  test("Generated public, redirectable API client has valid values", () {
    final client = generateAPICredentialPair(
      "a",
      null,
      redirectURI: "http://a.com",
    );
    expect(client.id, "a");
    expect(client.hashedSecret, isNull);
    expect(client.salt, isNull);
    expect(client.redirectURI, "http://a.com");
  });

  group("Self-describing password hashes", () {
    test("encode/verify round trip with recorded parameters", () {
      final hash = encodePasswordHash(
        "pw",
        "salt",
        hashRounds: 1500,
        hashLength: 16,
        hashFunction: sha512,
      );
      expect(hash, startsWith(r"$pbkdf2-sha512$i=1500$"));
      final params = PasswordHashParameters.tryParse(hash)!;
      expect(params.rounds, 1500);
      expect(params.keyLength, 16);
      expect(identical(params.hashFunction, sha512), isTrue);
      expect(verifyPasswordHash("pw", "salt", hash), isTrue);
      expect(verifyPasswordHash("pw", "pepper", hash), isFalse);
      expect(verifyPasswordHash("wp", "salt", hash), isFalse);
    });

    test("legacy bare base64 hashes still verify", () {
      final legacy = generatePasswordHash("pw", "salt");
      expect(PasswordHashParameters.tryParse(legacy), isNull);
      expect(verifyPasswordHash("pw", "salt", legacy), isTrue);
      expect(verifyPasswordHash("nope", "salt", legacy), isFalse);
      final legacy5k = generatePasswordHash("pw", "salt", hashRounds: 5000);
      expect(verifyPasswordHash("pw", "salt", legacy5k), isFalse);
      expect(
        verifyPasswordHash("pw", "salt", legacy5k, legacyHashRounds: 5000),
        isTrue,
      );
    });

    test("malformed self-describing hashes never verify", () {
      for (final bad in [
        r"$pbkdf2-sha256$i=0$AAAA",
        r"$pbkdf2-sha256$i=x$AAAA",
        r"$pbkdf2-nope$i=10$AAAA",
        r"$pbkdf2-sha256$i=10$",
        r"$pbkdf2-sha256$i=10$!!!",
        r"$pbkdf2-sha256$10$AAAA",
      ]) {
        expect(PasswordHashParameters.tryParse(bad), isNull, reason: bad);
        expect(verifyPasswordHash("pw", "salt", bad), isFalse, reason: bad);
      }
      expect(verifyPasswordHash("pw", "salt", null), isFalse);
    });

    test("AuthServer.needsRehash flags weaker and legacy hashes", () {
      final server = AuthServer(_NoDelegate(), hashRounds: 2000);
      expect(server.needsRehash(generatePasswordHash("pw", "s")), isTrue);
      expect(
        server.needsRehash(encodePasswordHash("pw", "s", hashRounds: 1000)),
        isTrue,
      );
      expect(server.needsRehash(server.hashPassword("pw", "s")), isFalse);
      expect(
        server.verifyPassword("pw", "s", server.hashPassword("pw", "s")),
        isTrue,
      );
    });
  });
}

class _NoDelegate extends AuthServerDelegate {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

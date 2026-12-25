import 'dart:convert';

import 'package:conduit_core/src/auth/_secret_compare.dart';
import 'package:conduit_core/src/auth/objects.dart';
import 'package:conduit_password_hash/conduit_password_hash.dart';
import 'package:crypto/crypto.dart';

export 'auth_code_controller.dart';
export 'auth_controller.dart';
export 'auth_redirect_controller.dart';
export 'authorization_parser.dart';
export 'authorization_server.dart';
export 'authorizer.dart';
export 'exceptions.dart';
export 'objects.dart';
export 'protocols.dart';
export 'validator.dart';

/// A utility method to generate a password hash using the PBKDF2 scheme.
///
///
String generatePasswordHash(
  String password,
  String salt, {
  int hashRounds = 1000,
  int hashLength = 32,
  Hash? hashFunction,
}) {
  final generator = PBKDF2(hashAlgorithm: hashFunction ?? sha256);
  return generator.generateBase64Key(password, salt, hashRounds, hashLength);
}

/// The prefix of every self-describing password hash; see
/// [encodePasswordHash].
const String passwordHashPrefix = r"$pbkdf2-";

const Map<String, Hash> _hashFunctionsByName = {
  "sha256": sha256,
  "sha512": sha512,
  "sha384": sha384,
  "sha224": sha224,
  "sha1": sha1,
  "md5": md5,
};

String _nameOfHashFunction(Hash hash) {
  for (final entry in _hashFunctionsByName.entries) {
    if (identical(entry.value, hash)) return entry.key;
  }
  throw ArgumentError.value(
    hash,
    "hashFunction",
    "has no name in a self-describing password hash; use one of "
        "${_hashFunctionsByName.keys.join(", ")}",
  );
}

/// The parameters recorded in a self-describing password hash.
class PasswordHashParameters(
  /// The PBKDF2 iteration count.
  final int rounds,

  /// The HMAC hash function.
  final Hash hashFunction,

  /// The derived key length in bytes.
  final int keyLength,

  /// The base64 derived key.
  final String key,
) {
  /// Parses [encoded] if it was produced by [encodePasswordHash]; returns
  /// null for any other string, including legacy bare base64 hashes.
  static PasswordHashParameters? tryParse(String? encoded) {
    if (encoded == null || !encoded.startsWith(passwordHashPrefix)) {
      return null;
    }
    // $pbkdf2-<name>$i=<rounds>$<base64 key>
    final parts = encoded.split(r"$");
    if (parts.length != 4 || parts[0].isNotEmpty) return null;
    final function = _hashFunctionsByName[parts[1].substring(7)];
    if (function == null || !parts[2].startsWith("i=")) return null;
    final rounds = int.tryParse(parts[2].substring(2));
    if (rounds == null || rounds < 1) return null;
    final List<int> keyBytes;
    try {
      keyBytes = base64.decode(parts[3]);
    } on FormatException {
      return null;
    }
    if (keyBytes.isEmpty) return null;
    return PasswordHashParameters(rounds, function, keyBytes.length, parts[3]);
  }
}

/// Hashes [password] with PBKDF2 and returns a self-describing string,
/// `$pbkdf2-<hash function>$i=<rounds>$<base64 key>`.
///
/// Because the iteration count and hash function travel with the hash,
/// [verifyPasswordHash] checks it without being told how it was made, and
/// the count can be raised later without invalidating stored hashes.
String encodePasswordHash(
  String password,
  String salt, {
  int hashRounds = defaultPasswordHashRounds,
  int hashLength = 32,
  Hash? hashFunction,
}) {
  final function = hashFunction ?? sha256;
  final key = generatePasswordHash(
    password,
    salt,
    hashRounds: hashRounds,
    hashLength: hashLength,
    hashFunction: function,
  );
  return "$passwordHashPrefix${_nameOfHashFunction(function)}\$i=$hashRounds\$$key";
}

/// The PBKDF2 iteration count for new password hashes.
///
/// PBKDF2 here is pure Dart, so each iteration costs more than in native
/// implementations: 100,000 iterations take roughly 125 ms in an AOT build
/// and longer under the JIT. That is below OWASP's 600,000 for
/// PBKDF2-HMAC-SHA256; raise [AuthServer.hashRounds] if your login rate
/// allows it. Existing hashes are upgraded on the next successful login.
const int defaultPasswordHashRounds = 100000;

/// Whether [password] and [salt] produce [storedHash].
///
/// [storedHash] may be a self-describing hash from [encodePasswordHash],
/// whose own parameters are used, or a legacy bare base64 PBKDF2 key from
/// [generatePasswordHash], checked with [legacyHashRounds],
/// [legacyHashLength] and [legacyHashFunction]. The comparison runs in
/// constant time. A null [storedHash] never matches.
bool verifyPasswordHash(
  String password,
  String salt,
  String? storedHash, {
  int legacyHashRounds = 1000,
  int legacyHashLength = 32,
  Hash? legacyHashFunction,
}) {
  if (storedHash == null) return false;
  if (storedHash.startsWith(passwordHashPrefix)) {
    final params = PasswordHashParameters.tryParse(storedHash);
    if (params == null) return false;
    final key = generatePasswordHash(
      password,
      salt,
      hashRounds: params.rounds,
      hashLength: params.keyLength,
      hashFunction: params.hashFunction,
    );
    return secretsEqual(key, params.key);
  }
  return secretsEqual(
    generatePasswordHash(
      password,
      salt,
      hashRounds: legacyHashRounds,
      hashLength: legacyHashLength,
      hashFunction: legacyHashFunction,
    ),
    storedHash,
  );
}

/// A utility method to generate a random base64 salt.
///
///
String generateRandomSalt({int hashLength = 32}) {
  return generateAsBase64String(hashLength);
}

/// A utility method to generate a ClientID and Client Secret Pair.
///
/// [secret] may be null. If secret is null, the return value is a 'public' client. Otherwise, the
/// client is 'confidential'. Public clients must not include a client secret when sent to the
/// authorization server. Confidential clients must include the secret in all requests. Use public clients when
/// the source code of the client application is visible, i.e. a JavaScript browser application.
///
/// Any client that allows the authorization code flow must include [redirectURI].
///
/// Note that [secret] is hashed with a randomly generated salt, and therefore cannot be retrieved
/// later. The plain-text secret must be stored securely elsewhere.
AuthClient generateAPICredentialPair(
  String clientID,
  String? secret, {
  String? redirectURI,
  int hashLength = 32,
  int hashRounds = defaultPasswordHashRounds,
  Hash? hashFunction,
}) {
  if (secret == null) {
    return AuthClient.public(clientID, redirectURI: redirectURI);
  }

  final salt = generateRandomSalt(hashLength: hashLength);
  final hashed = encodePasswordHash(
    secret,
    salt,
    hashRounds: hashRounds,
    hashLength: hashLength,
    hashFunction: hashFunction,
  );

  return AuthClient.withRedirectURI(clientID, hashed, salt, redirectURI);
}

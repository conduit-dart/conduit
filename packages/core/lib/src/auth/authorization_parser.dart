import 'dart:convert';

abstract class const AuthorizationParser<T>() {
  T parse(String authorizationHeader);
}

/// Parses a Bearer token from an Authorization header.
class AuthorizationBearerParser extends AuthorizationParser<String?> {
  const new();

  /// Parses a Bearer token from [authorizationHeader]. If the header is malformed or doesn't exist,
  /// throws an [AuthorizationParserException]. Otherwise, returns the [String] representation of the bearer token.
  ///
  /// For example, if the input to this method is "Bearer token" it would return 'token'.
  ///
  /// If [authorizationHeader] is malformed or null, throws an [AuthorizationParserException].
  @override
  String? parse(String authorizationHeader) {
    if (authorizationHeader.isEmpty) {
      throw AuthorizationParserException(
        AuthorizationParserExceptionReason.missing,
      );
    }

    // Anchored: the header must start with the scheme. The scheme name is
    // case-insensitive (RFC 7235 §2.1).
    final match = _bearer.firstMatch(authorizationHeader);
    if (match == null) {
      throw AuthorizationParserException(
        AuthorizationParserExceptionReason.malformed,
      );
    }
    return match[1];
  }
}

/// A structure to hold Basic authorization credentials.
///
/// See [AuthorizationBasicParser] for getting instances of this type.
class AuthBasicCredentials {
  /// The username of a Basic Authorization header.
  late final String username;

  /// The password of a Basic Authorization header.
  late final String password;

  /// The username; the password is never included, so credentials don't
  /// end up in logs through string interpolation.
  @override
  String toString() => "$username:<redacted>";
}

/// Parses a Basic Authorization header.
class const AuthorizationBasicParser()
    extends AuthorizationParser<AuthBasicCredentials> {
  /// Returns a [AuthBasicCredentials] containing the username and password
  /// base64 encoded in [authorizationHeader]. For example, if the input to this method
  /// was 'Basic base64String' it would decode the base64String
  /// and return the username and password by splitting that decoded string around the character ':'.
  ///
  /// If [authorizationHeader] is malformed or null, throws an [AuthorizationParserException].
  @override
  AuthBasicCredentials parse(String? authorizationHeader) {
    if (authorizationHeader == null) {
      throw AuthorizationParserException(
        AuthorizationParserExceptionReason.missing,
      );
    }

    final match = _basic.firstMatch(authorizationHeader);
    if (match == null) {
      throw AuthorizationParserException(
        AuthorizationParserExceptionReason.malformed,
      );
    }

    final base64String = match[1]!;
    String decodedCredentials;
    try {
      final bytes = const Base64Decoder().convert(base64String);
      // RFC 7617 §2.1: UTF-8 is the only charset a server may advertise.
      // Fall back to Latin-1 for clients that send raw 8-bit bytes.
      try {
        decodedCredentials = utf8.decode(bytes);
      } on FormatException {
        decodedCredentials = latin1.decode(bytes);
      }
    } catch (e) {
      throw AuthorizationParserException(
        AuthorizationParserExceptionReason.malformed,
      );
    }

    // RFC 7617 §2: the user-id may not contain a colon, but the password
    // may. Split on the first colon only, otherwise valid passwords
    // containing `:` are rejected as malformed.
    final colonIdx = decodedCredentials.indexOf(":");
    if (colonIdx == -1) {
      throw AuthorizationParserException(
        AuthorizationParserExceptionReason.malformed,
      );
    }

    return AuthBasicCredentials()
      ..username = decodedCredentials.substring(0, colonIdx)
      ..password = decodedCredentials.substring(colonIdx + 1);
  }
}

/// The reason either [AuthorizationBearerParser] or [AuthorizationBasicParser] failed.
enum AuthorizationParserExceptionReason { missing, malformed }

/// An exception indicating why Authorization parsing failed.
class AuthorizationParserException implements Exception {
  new(this.reason);

  AuthorizationParserExceptionReason reason;
}

final RegExp _bearer = RegExp(r"^Bearer +(\S.*?)\s*$", caseSensitive: false);
final RegExp _basic = RegExp(r"^Basic +(\S+)\s*$", caseSensitive: false);

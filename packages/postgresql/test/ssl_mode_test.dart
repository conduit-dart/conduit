import 'package:conduit_postgresql/conduit_postgresql.dart';
import 'package:postgres/postgres.dart' show SslMode;
import 'package:test/test.dart';

void main() {
  test("Known SSL modes parse", () {
    expect(null.toSslMode(), SslMode.disable);
    expect("disable".toSslMode(), SslMode.disable);
    expect("require".toSslMode(), SslMode.require);
    expect("verifyFull".toSslMode(), SslMode.verifyFull);
    expect("verify-full".toSslMode(), SslMode.verifyFull);
    expect("VERIFY_FULL".toSslMode(), SslMode.verifyFull);
  });

  test("Unknown SSL modes fail instead of disabling TLS", () {
    for (final bad in ["verify-ful", "prefer", "true", "on", ""]) {
      expect(bad.toSslMode, throwsArgumentError, reason: bad);
    }
  });

  test("The store rejects an unknown SSL mode at construction", () {
    expect(
      () => PostgreSQLPersistentStore(
        "u",
        "p",
        "h",
        5432,
        "d",
        sslMode: "requir",
      ),
      throwsArgumentError,
    );
    expect(
      PostgreSQLPersistentStore(
        "u",
        "p",
        "h",
        5432,
        "d",
        sslMode: "verify-full",
      ).isSSLConnection,
      isTrue,
    );
  });
}

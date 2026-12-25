# Migration Notes

* [4.1.8](4.1.8.md)
* [4.3.6](4.3.6.md)
* [6.0](6.0.md) — `ServiceRegistry` removed, snake_case naming (opt-in),
  `PostgresTestConfig` defaults, Dart `>=3.11.0`, `conduit_common_test`
  retired.
* [7.0](7.0.md) — `conduit build` retired, `build_runner` + `dart compile exe`
  is the new AOT path; first publish of `conduit_sqlite`, `_mysql`,
  `_graph`, `_graph_neo4j`, `_graphql`; unified `PersistenceContext`;
  dialect-agnostic `newQuery<T>`; Dart `>=3.12.0`. §10 tracks what is on
  `master` for the next release (Dart `>=3.13.0`, shared lint floor,
  `analyzer ^13`).
* [8.0](8.0.md) — security release: `FileController` path traversal fixed;
  OAuth tokens stored as digests (users sign in again); self-describing
  PBKDF2 hashes at 100k rounds, upgraded on login; implicit grant off by
  default; GraphQL schema derivation no longer exposes `managed_auth`
  tables or `omitByDefault` columns, plus query limits; strict Postgres
  `sslMode`.

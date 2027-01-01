## 8.0.1

> Note: This release has breaking changes.

 - **REFACTOR**: adopt Dart 3.13 constructor lints and primary constructors ([#311](https://github.com/conduit-dart/conduit/issues/311)). ([cf429554](https://github.com/conduit-dart/conduit/commit/cf429554b687d95adb012beface870783dfaa707))
 - **REFACTOR**(core): lift query builders to dialect-agnostic core; wire SQLite + MySQL newQuery ([#275](https://github.com/conduit-dart/conduit/issues/275)). ([6f5d4a00](https://github.com/conduit-dart/conduit/commit/6f5d4a00e9c3fcfd9ca2cb72423db245e4140762))
 - **FIX**(core): rename duplicate predicate keys for :name dialects in QueryPredicate.and ([#318](https://github.com/conduit-dart/conduit/issues/318)). ([9e3c3923](https://github.com/conduit-dart/conduit/commit/9e3c392328853a4415d38a8bf3a1e2821b027e34))
 - **FIX**(publish): satisfy pub publish layout for the v7.0.0 dry-run gate ([#292](https://github.com/conduit-dart/conduit/issues/292)). ([95b33d72](https://github.com/conduit-dart/conduit/commit/95b33d726e211b32a806933f53f52900a9161344))
 - **FEAT**(sqlite): Document/JSON column support + ORM doc reconciliation ([#299](https://github.com/conduit-dart/conduit/issues/299)). ([71d1be7d](https://github.com/conduit-dart/conduit/commit/71d1be7da2c86286874597760a68ad9c33303d27))
 - **FEAT**(cli,test): multi-backend test harness + connection-string dispatch ([#268](https://github.com/conduit-dart/conduit/issues/268)). ([b2e81285](https://github.com/conduit-dart/conduit/commit/b2e81285afe088c7cfbffb4cefe9e552df051f2f))
 - **FEAT**(sqlite): add conduit_sqlite backend (schema + raw execute; ORM path deferred) ([#264](https://github.com/conduit-dart/conduit/issues/264)). ([097a3f8f](https://github.com/conduit-dart/conduit/commit/097a3f8f1623a6ec9e1bc7e5aad463a9df1e1ac2))
 - **BREAKING** **FIX**: complete Conduit 8.0.0 database, file and refresh-token safeguards ([#365](https://github.com/conduit-dart/conduit/issues/365)). ([40c84a99](https://github.com/conduit-dart/conduit/commit/40c84a9953fbb5f603b3d54b65fc6a79040e107b))
 - **BREAKING** **FEAT**: conduit 8.0.0 security release ([#359](https://github.com/conduit-dart/conduit/issues/359)). ([4843fe8a](https://github.com/conduit-dart/conduit/commit/4843fe8a17816c832aa4642e46d1488f6d9f1044))
 - **BREAKING** **BUILD**: hardening pass — Dart 3.13 floor, format/coverage/advisory CI, predicate render goldens, release docs ([#304](https://github.com/conduit-dart/conduit/issues/304)). ([dd48da2c](https://github.com/conduit-dart/conduit/commit/dd48da2c303c8bda1f295686801d7d973bd32f10))

## 8.0.0

> Note: Security release. Breaking changes are listed in [the 8.0 migration guide](https://github.com/conduit-dart/conduit/blob/master/docs/migration/8.0.md).

 - **FIX**(sqlite): `LIKE` predicates declare `ESCAPE '\\'`, so `%` and `_` in `contains` / `beginsWith` / `endsWith` match literally ([#354](https://github.com/conduit-dart/conduit/pull/354)).
 - **FIX**(sqlite): `DateTime` values are stored as ISO-8601 text and read back as `DateTime`, so `ManagedAuthDelegate` works on SQLite ([#354](https://github.com/conduit-dart/conduit/pull/354)).

## 7.0.0

> Note: First publish to pub.dev. Requires Dart SDK >=3.12.0.

 - **FEAT**: add conduit_sqlite backend (schema + raw execute; ORM path deferred) ([#264](https://github.com/conduit-dart/conduit/pull/264)).
 - **FEAT**: multi-backend test harness + connection-string dispatch ([#268](https://github.com/conduit-dart/conduit/pull/268)).
 - **REFACTOR**: lift query builders to dialect-agnostic core; wire SQLite + MySQL newQuery ([#275](https://github.com/conduit-dart/conduit/pull/275)).
 - **FEAT**: `Document` (JSON-as-TEXT) column support — JSON-encode on write / decode on read via the new `SqlDialect.decodeValue` seam (Postgres `jsonb` path unchanged).
 - **TEST**: cover `hasMany` `ManagedSet` eager-fetch (`join(set:)`) and `Document` round-trips; reconcile the README / usage docs / docstrings to reflect the now-complete `newQuery<T>` ORM surface.

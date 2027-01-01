## 8.0.1

> Note: This release has breaking changes.

 - **REFACTOR**: adopt Dart 3.13 constructor lints and primary constructors ([#311](https://github.com/conduit-dart/conduit/issues/311)). ([cf429554](https://github.com/conduit-dart/conduit/commit/cf429554b687d95adb012beface870783dfaa707))
 - **REFACTOR**(core): lift query builders to dialect-agnostic core; wire SQLite + MySQL newQuery ([#275](https://github.com/conduit-dart/conduit/issues/275)). ([6f5d4a00](https://github.com/conduit-dart/conduit/commit/6f5d4a00e9c3fcfd9ca2cb72423db245e4140762))
 - **FIX**(core): rename duplicate predicate keys for :name dialects in QueryPredicate.and ([#318](https://github.com/conduit-dart/conduit/issues/318)). ([9e3c3923](https://github.com/conduit-dart/conduit/commit/9e3c392328853a4415d38a8bf3a1e2821b027e34))
 - **FIX**(test): exclude integration-tagged suites from a plain dart test ([#306](https://github.com/conduit-dart/conduit/issues/306)). ([444eaf32](https://github.com/conduit-dart/conduit/commit/444eaf32b7ffee6f0a45ac0a24133320f191a660))
 - **FIX**(publish): satisfy pub publish layout for the v7.0.0 dry-run gate ([#292](https://github.com/conduit-dart/conduit/issues/292)). ([95b33d72](https://github.com/conduit-dart/conduit/commit/95b33d726e211b32a806933f53f52900a9161344))
 - **FEAT**(cli,test): multi-backend test harness + connection-string dispatch ([#268](https://github.com/conduit-dart/conduit/issues/268)). ([b2e81285](https://github.com/conduit-dart/conduit/commit/b2e81285afe088c7cfbffb4cefe9e552df051f2f))
 - **FEAT**(mysql): add conduit_mysql backend + QueryPredicate AST migration ([#267](https://github.com/conduit-dart/conduit/issues/267)). ([387b1966](https://github.com/conduit-dart/conduit/commit/387b196699402863e80b4075eb76c47fdb3a2fe9))
 - **FEAT**: Mysql ORM alpha. ([ed34cab5](https://github.com/conduit-dart/conduit/commit/ed34cab57d26ab9079542e563f58fd0a02f678c1))
 - **BREAKING** **FIX**: complete Conduit 8.0.0 database, file and refresh-token safeguards ([#365](https://github.com/conduit-dart/conduit/issues/365)). ([40c84a99](https://github.com/conduit-dart/conduit/commit/40c84a9953fbb5f603b3d54b65fc6a79040e107b))
 - **BREAKING** **FEAT**: conduit 8.0.0 security release ([#359](https://github.com/conduit-dart/conduit/issues/359)). ([4843fe8a](https://github.com/conduit-dart/conduit/commit/4843fe8a17816c832aa4642e46d1488f6d9f1044))
 - **BREAKING** **BUILD**: hardening pass — Dart 3.13 floor, format/coverage/advisory CI, predicate render goldens, release docs ([#304](https://github.com/conduit-dart/conduit/issues/304)). ([dd48da2c](https://github.com/conduit-dart/conduit/commit/dd48da2c303c8bda1f295686801d7d973bd32f10))

## 8.0.0

 - **BREAKING**: MySQL connections require TLS and reject untrusted certificates by default. Explicitly pass `secure: false` only for isolated local tests.

## 7.0.0

> Note: First publish to pub.dev. Requires Dart SDK >=3.12.0.

 - **FEAT**: add conduit_mysql backend + QueryPredicate AST migration ([#267](https://github.com/conduit-dart/conduit/pull/267)).
 - **FEAT**: multi-backend test harness + connection-string dispatch ([#268](https://github.com/conduit-dart/conduit/pull/268)).
 - **REFACTOR**: lift query builders to dialect-agnostic core; wire SQLite + MySQL newQuery ([#275](https://github.com/conduit-dart/conduit/pull/275)).

## 8.0.1

> Note: This release has breaking changes.

 - **REFACTOR**: adopt Dart 3.13 constructor lints and primary constructors ([#311](https://github.com/conduit-dart/conduit/issues/311)). ([cf429554](https://github.com/conduit-dart/conduit/commit/cf429554b687d95adb012beface870783dfaa707))
 - **REFACTOR**(dart3): centralize lints + dart fix sweep + switch expressions ([#294](https://github.com/conduit-dart/conduit/issues/294)). ([7950acbd](https://github.com/conduit-dart/conduit/commit/7950acbdfee4736b586b3d8798c2051d61b99c07))
 - **FIX**(publish): satisfy pub publish layout for the v7.0.0 dry-run gate ([#292](https://github.com/conduit-dart/conduit/issues/292)). ([95b33d72](https://github.com/conduit-dart/conduit/commit/95b33d726e211b32a806933f53f52900a9161344))
 - **FEAT**(graph_neo4j): Neo4j backend for conduit_graph ([#269](https://github.com/conduit-dart/conduit/issues/269)). ([efa04d1b](https://github.com/conduit-dart/conduit/commit/efa04d1bdded476f01236753ecdf4ce172449e60))
 - **BREAKING** **FEAT**: conduit 8.0.0 security release ([#359](https://github.com/conduit-dart/conduit/issues/359)). ([4843fe8a](https://github.com/conduit-dart/conduit/commit/4843fe8a17816c832aa4642e46d1488f6d9f1044))
 - **BREAKING** **BUILD**: hardening pass — Dart 3.13 floor, format/coverage/advisory CI, predicate render goldens, release docs ([#304](https://github.com/conduit-dart/conduit/issues/304)). ([dd48da2c](https://github.com/conduit-dart/conduit/commit/dd48da2c303c8bda1f295686801d7d973bd32f10))

## 8.0.0

> Note: Security release. Breaking changes are listed in [the 8.0 migration guide](https://github.com/conduit-dart/conduit/blob/master/docs/migration/8.0.md).

 - **FEAT**(graph_neo4j): `bolt+s://` (verified TLS) and `bolt+ssc://` (self-signed TLS), plus `securityContext` ([#353](https://github.com/conduit-dart/conduit/pull/353)).
 - **FIX**(graph_neo4j): `BoltConnection.connect` listened to its socket twice and always failed. It now uses one subscription ([#353](https://github.com/conduit-dart/conduit/pull/353)).

## 7.0.0

> Note: First publish to pub.dev. Requires Dart SDK >=3.12.0 and conduit_graph 7.0.0.

 - **FEAT**: Neo4j backend for conduit_graph ([#269](https://github.com/conduit-dart/conduit/pull/269)).

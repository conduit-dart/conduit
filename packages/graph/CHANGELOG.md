## 8.0.1

> Note: This release has breaking changes.

 - **REFACTOR**: adopt Dart 3.13 constructor lints and primary constructors ([#311](https://github.com/conduit-dart/conduit/issues/311)). ([cf429554](https://github.com/conduit-dart/conduit/commit/cf429554b687d95adb012beface870783dfaa707))
 - **REFACTOR**(dart3): centralize lints + dart fix sweep + switch expressions ([#294](https://github.com/conduit-dart/conduit/issues/294)). ([7950acbd](https://github.com/conduit-dart/conduit/commit/7950acbdfee4736b586b3d8798c2051d61b99c07))
 - **FIX**(publish): satisfy pub publish layout for the v7.0.0 dry-run gate ([#292](https://github.com/conduit-dart/conduit/issues/292)). ([95b33d72](https://github.com/conduit-dart/conduit/commit/95b33d726e211b32a806933f53f52900a9161344))
 - **FEAT**(graph): add conduit_graph package — GraphNode/GraphEdge type system + GraphPersistentStore abstraction ([#266](https://github.com/conduit-dart/conduit/issues/266)). ([76e7f93d](https://github.com/conduit-dart/conduit/commit/76e7f93d21b72336265c492f07fe8f90fca37a54))
 - **BREAKING** **FEAT**: conduit 8.0.0 security release ([#359](https://github.com/conduit-dart/conduit/issues/359)). ([4843fe8a](https://github.com/conduit-dart/conduit/commit/4843fe8a17816c832aa4642e46d1488f6d9f1044))
 - **BREAKING** **BUILD**: hardening pass — Dart 3.13 floor, format/coverage/advisory CI, predicate render goldens, release docs ([#304](https://github.com/conduit-dart/conduit/issues/304)). ([dd48da2c](https://github.com/conduit-dart/conduit/commit/dd48da2c303c8bda1f295686801d7d973bd32f10))

## 8.0.0

 - **CHORE**: version bump to 8.0.0 to keep the workspace in lockstep. No changes in this package.

## 7.0.0

> Note: First publish to pub.dev. Requires Dart SDK >=3.12.0.

 - **FEAT**: add conduit_graph package — GraphNode/GraphEdge type system + GraphPersistentStore abstraction ([#266](https://github.com/conduit-dart/conduit/pull/266)).

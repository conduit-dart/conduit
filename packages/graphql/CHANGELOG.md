## 8.0.1

> Note: This release has breaking changes.

 - **REFACTOR**: adopt Dart 3.13 constructor lints and primary constructors ([#311](https://github.com/conduit-dart/conduit/issues/311)). ([cf429554](https://github.com/conduit-dart/conduit/commit/cf429554b687d95adb012beface870783dfaa707))
 - **REFACTOR**(dart3): centralize lints + dart fix sweep + switch expressions ([#294](https://github.com/conduit-dart/conduit/issues/294)). ([7950acbd](https://github.com/conduit-dart/conduit/commit/7950acbdfee4736b586b3d8798c2051d61b99c07))
 - **FIX**(test): exclude integration-tagged suites from a plain dart test ([#306](https://github.com/conduit-dart/conduit/issues/306)). ([444eaf32](https://github.com/conduit-dart/conduit/commit/444eaf32b7ffee6f0a45ac0a24133320f191a660))
 - **FIX**(publish): satisfy pub publish layout for the v7.0.0 dry-run gate ([#292](https://github.com/conduit-dart/conduit/issues/292)). ([95b33d72](https://github.com/conduit-dart/conduit/commit/95b33d726e211b32a806933f53f52900a9161344))
 - **FEAT**(graphql): cross-source dispatch + field-level auth (G5 capstone) ([#279](https://github.com/conduit-dart/conduit/issues/279)). ([2ccc90f4](https://github.com/conduit-dart/conduit/commit/2ccc90f4e4554dbd4111ccec44fdfb8f95e48899))
 - **FEAT**(graphql): graph resolvers + GraphDataModel schema derivation (G4) ([#277](https://github.com/conduit-dart/conduit/issues/277)). ([f566b3b4](https://github.com/conduit-dart/conduit/commit/f566b3b4a7dfe7f9f33dfa8ede301ad7b89faf19))
 - **FEAT**(graphql): SQL resolvers + dataloader (G3) ([#278](https://github.com/conduit-dart/conduit/issues/278)). ([205e67dd](https://github.com/conduit-dart/conduit/commit/205e67dd4b3ac2cdf21a89823befe9e7fa7907cf))
 - **FEAT**(graphql): SchemaBuilder.fromManagedDataModel + custom scalars (G2) ([#276](https://github.com/conduit-dart/conduit/issues/276)). ([9927d96a](https://github.com/conduit-dart/conduit/commit/9927d96a94e45f15ebeeb8ae4717baec959b6a41))
 - **FEAT**(graphql): conduit_graphql skeleton + GraphQLController (G1) ([#273](https://github.com/conduit-dart/conduit/issues/273)). ([0c8d2673](https://github.com/conduit-dart/conduit/commit/0c8d2673012c71ee005c4ee550c7b274e22162b0))
 - **BREAKING** **FEAT**: conduit 8.0.0 security release ([#359](https://github.com/conduit-dart/conduit/issues/359)). ([4843fe8a](https://github.com/conduit-dart/conduit/commit/4843fe8a17816c832aa4642e46d1488f6d9f1044))
 - **BREAKING** **BUILD**: hardening pass — Dart 3.13 floor, format/coverage/advisory CI, predicate render goldens, release docs ([#304](https://github.com/conduit-dart/conduit/issues/304)). ([dd48da2c](https://github.com/conduit-dart/conduit/commit/dd48da2c303c8bda1f295686801d7d973bd32f10))

## 8.0.0

> Note: Security release. Breaking changes are listed in [the 8.0 migration guide](https://github.com/conduit-dart/conduit/blob/master/docs/migration/8.0.md).

 - **BREAKING** **SECURITY**(graphql): derived schemas no longer expose the OAuth storage entities (`_authtoken`, `_authclient`) or `omitByDefault` columns (`hashedPassword`, `salt`), including in filter and sort inputs. Use `SchemaBuilder(includeEntity:, includeAttribute:)` to choose what is exposed ([#348](https://github.com/conduit-dart/conduit/pull/348)).
 - **BREAKING**(graphql): `GraphQLController` rejects documents deeper than `maxDepth` (15) or with more than `maxFieldSelections` (1000) fields, and reports resolver exceptions as "Internal server error" unless `exposeErrorDetails`. `SqlResolverFactory.maxListResults` caps lists at 1000 ([#348](https://github.com/conduit-dart/conduit/pull/348)).

## 7.0.0

> Note: First publish to pub.dev. Requires Dart SDK >=3.12.0.

 - **FEAT**: conduit_graphql skeleton + GraphQLController (G1) ([#273](https://github.com/conduit-dart/conduit/pull/273)).
 - **FEAT**: SchemaBuilder.fromManagedDataModel + custom scalars (G2) ([#276](https://github.com/conduit-dart/conduit/pull/276)).
 - **FEAT**: SQL resolvers + dataloader (G3) ([#278](https://github.com/conduit-dart/conduit/pull/278)).

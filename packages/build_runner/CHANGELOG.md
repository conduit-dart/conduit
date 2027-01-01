## 8.0.1

> Note: This release has breaking changes.

 - **REFACTOR**: adopt Dart 3.13 constructor lints and primary constructors ([#311](https://github.com/conduit-dart/conduit/issues/311)). ([cf429554](https://github.com/conduit-dart/conduit/commit/cf429554b687d95adb012beface870783dfaa707))
 - **REFACTOR**(dart3): centralize lints + dart fix sweep + switch expressions ([#294](https://github.com/conduit-dart/conduit/issues/294)). ([7950acbd](https://github.com/conduit-dart/conduit/commit/7950acbdfee4736b586b3d8798c2051d61b99c07))
 - **FIX**(publish): satisfy pub publish layout for the v7.0.0 dry-run gate ([#292](https://github.com/conduit-dart/conduit/issues/292)). ([95b33d72](https://github.com/conduit-dart/conduit/commit/95b33d726e211b32a806933f53f52900a9161344))
 - **FEAT**(build_runner): specialize body cast for known container types ([#259](https://github.com/conduit-dart/conduit/issues/259)). ([d226d9ab](https://github.com/conduit-dart/conduit/commit/d226d9ab72700ac56d93cc1b545361e055a48686))
 - **BREAKING** **FEAT**: conduit 8.0.0 security release ([#359](https://github.com/conduit-dart/conduit/issues/359)). ([4843fe8a](https://github.com/conduit-dart/conduit/commit/4843fe8a17816c832aa4642e46d1488f6d9f1044))
 - **BREAKING** **BUILD**: hardening pass — Dart 3.13 floor, format/coverage/advisory CI, predicate render goldens, release docs ([#304](https://github.com/conduit-dart/conduit/issues/304)). ([dd48da2c](https://github.com/conduit-dart/conduit/commit/dd48da2c303c8bda1f295686801d7d973bd32f10))

## 8.0.0

 - **CHORE**: version bump to 8.0.0 to keep the workspace in lockstep. No changes in this package.

## 7.0.0

> Note: Breaking constraint change — minimum Dart SDK is now `>=3.12.0`. Major version bump because raising the minimum SDK is breaking per pub semver convention.

 - **REFACTOR**: bump minimum Dart SDK to `>=3.12.0` ([#250](https://github.com/conduit-dart/conduit/pull/250)).

## 6.0.0

 - **REFACTOR**(db): extract SqlDialect abstraction from postgresql package ([#263](https://github.com/conduit-dart/conduit/issues/263)). ([37614c0c](https://github.com/conduit-dart/conduit/commit/37614c0cfa1e8151afca13a674c43f87c044c1f6))
 - **FIX**(core): tolerate per-builder failures in mirror DataModelCompiler ([#253](https://github.com/conduit-dart/conduit/issues/253)). ([ca31856a](https://github.com/conduit-dart/conduit/commit/ca31856a7609133ce3f5322cd220c7cf76dd1973))
 - **DOCS**: add REFACTOR_CONTEXT.md architecture snapshot ([#247](https://github.com/conduit-dart/conduit/issues/247)). ([e6248ca2](https://github.com/conduit-dart/conduit/commit/e6248ca2177c25ec93bbca9bf7dc3d94868f3c8f))

## 6.0.0

> Note: This release has breaking changes.

 - **FIX**(core): tolerate per-builder failures in mirror DataModelCompiler ([#253](https://github.com/conduit-dart/conduit/issues/253)). ([ca31856a](https://github.com/conduit-dart/conduit/commit/ca31856a7609133ce3f5322cd220c7cf76dd1973))
 - **DOCS**: add REFACTOR_CONTEXT.md architecture snapshot ([#247](https://github.com/conduit-dart/conduit/issues/247)). ([e6248ca2](https://github.com/conduit-dart/conduit/commit/e6248ca2177c25ec93bbca9bf7dc3d94868f3c8f))
 - **BREAKING** **FIX**(http): safer CORS default + runtime guard against credentialed wildcard ([#262](https://github.com/conduit-dart/conduit/issues/262)). ([8bd93781](https://github.com/conduit-dart/conduit/commit/8bd937813ffffbcc122802e9a9915458950db129))

## 6.0.0

 - **FIX**(core): tolerate per-builder failures in mirror DataModelCompiler ([#253](https://github.com/conduit-dart/conduit/issues/253)). ([ca31856a](https://github.com/conduit-dart/conduit/commit/ca31856a7609133ce3f5322cd220c7cf76dd1973))
 - **FEAT**(security): constant-time secret compare + basic-auth parse fix + unbiased token RNG ([#260](https://github.com/conduit-dart/conduit/issues/260)). ([0de1bef7](https://github.com/conduit-dart/conduit/commit/0de1bef7e3e5f6eafa579118f2902cc5cb165d23))
 - **DOCS**: add REFACTOR_CONTEXT.md architecture snapshot ([#247](https://github.com/conduit-dart/conduit/issues/247)). ([e6248ca2](https://github.com/conduit-dart/conduit/commit/e6248ca2177c25ec93bbca9bf7dc3d94868f3c8f))

## 6.0.0

 - **FIX**(core): tolerate per-builder failures in mirror DataModelCompiler ([#253](https://github.com/conduit-dart/conduit/issues/253)). ([ca31856a](https://github.com/conduit-dart/conduit/commit/ca31856a7609133ce3f5322cd220c7cf76dd1973))
 - **FEAT**(build_runner): specialize body cast for known container types ([#259](https://github.com/conduit-dart/conduit/issues/259)). ([d226d9ab](https://github.com/conduit-dart/conduit/commit/d226d9ab72700ac56d93cc1b545361e055a48686))
 - **DOCS**: add REFACTOR_CONTEXT.md architecture snapshot ([#247](https://github.com/conduit-dart/conduit/issues/247)). ([e6248ca2](https://github.com/conduit-dart/conduit/commit/e6248ca2177c25ec93bbca9bf7dc3d94868f3c8f))

## 6.0.0

 - **FIX**(core): tolerate per-builder failures in mirror DataModelCompiler ([#253](https://github.com/conduit-dart/conduit/issues/253)). ([ca31856a](https://github.com/conduit-dart/conduit/commit/ca31856a7609133ce3f5322cd220c7cf76dd1973))
 - **FEAT**(cli): conduit serve --watch reloads on dart file changes ([#256](https://github.com/conduit-dart/conduit/issues/256)). ([cb502821](https://github.com/conduit-dart/conduit/commit/cb5028211b3e866b10680926a3e5dd060d28176b))
 - **DOCS**: add REFACTOR_CONTEXT.md architecture snapshot ([#247](https://github.com/conduit-dart/conduit/issues/247)). ([e6248ca2](https://github.com/conduit-dart/conduit/commit/e6248ca2177c25ec93bbca9bf7dc3d94868f3c8f))

## 6.0.0

 - **FIX**(core): tolerate per-builder failures in mirror DataModelCompiler ([#253](https://github.com/conduit-dart/conduit/issues/253)). ([ca31856a](https://github.com/conduit-dart/conduit/commit/ca31856a7609133ce3f5322cd220c7cf76dd1973))
 - **FEAT**(cli): conduit db rebuild — drop+regenerate+upgrade in one shot ([#257](https://github.com/conduit-dart/conduit/issues/257)). ([badfd9c8](https://github.com/conduit-dart/conduit/commit/badfd9c85ba96607fe1233e5e217bd996e2ab810))
 - **DOCS**: add REFACTOR_CONTEXT.md architecture snapshot ([#247](https://github.com/conduit-dart/conduit/issues/247)). ([e6248ca2](https://github.com/conduit-dart/conduit/commit/e6248ca2177c25ec93bbca9bf7dc3d94868f3c8f))

## 6.0.0

 - **FIX**(core): tolerate per-builder failures in mirror DataModelCompiler ([#253](https://github.com/conduit-dart/conduit/issues/253)). ([ca31856a](https://github.com/conduit-dart/conduit/commit/ca31856a7609133ce3f5322cd220c7cf76dd1973))
 - **FEAT**(test): multipart and form-urlencoded body support in test Agent ([#255](https://github.com/conduit-dart/conduit/issues/255)). ([8b68ae58](https://github.com/conduit-dart/conduit/commit/8b68ae58bc9731857d00af1eb2d50928c6da0ad9))
 - **DOCS**: add REFACTOR_CONTEXT.md architecture snapshot ([#247](https://github.com/conduit-dart/conduit/issues/247)). ([e6248ca2](https://github.com/conduit-dart/conduit/commit/e6248ca2177c25ec93bbca9bf7dc3d94868f3c8f))

## 6.0.0

 - **FIX**(ci): reconcile Release workflow with workspace SDK floor 3.12 ([#254](https://github.com/conduit-dart/conduit/issues/254)). ([3bf99286](https://github.com/conduit-dart/conduit/commit/3bf99286db82ce4d11e68852388fbe1362b42dee))
 - **FIX**(core): tolerate per-builder failures in mirror DataModelCompiler ([#253](https://github.com/conduit-dart/conduit/issues/253)). ([ca31856a](https://github.com/conduit-dart/conduit/commit/ca31856a7609133ce3f5322cd220c7cf76dd1973))
 - **DOCS**: add REFACTOR_CONTEXT.md architecture snapshot ([#247](https://github.com/conduit-dart/conduit/issues/247)). ([e6248ca2](https://github.com/conduit-dart/conduit/commit/e6248ca2177c25ec93bbca9bf7dc3d94868f3c8f))

## 6.0.0

 - **FIX**(core): tolerate per-builder failures in mirror DataModelCompiler ([#253](https://github.com/conduit-dart/conduit/issues/253)). ([ca31856a](https://github.com/conduit-dart/conduit/commit/ca31856a7609133ce3f5322cd220c7cf76dd1973))
 - **DOCS**: add REFACTOR_CONTEXT.md architecture snapshot ([#247](https://github.com/conduit-dart/conduit/issues/247)). ([e6248ca2](https://github.com/conduit-dart/conduit/commit/e6248ca2177c25ec93bbca9bf7dc3d94868f3c8f))

## 6.0.0

 - **FIX**(core): tolerate per-builder failures in mirror DataModelCompiler ([#253](https://github.com/conduit-dart/conduit/issues/253)). ([ca31856a](https://github.com/conduit-dart/conduit/commit/ca31856a7609133ce3f5322cd220c7cf76dd1973))

# 6.0.0

- Initial scaffold (phase 0 of the AOT-without-conduit-build migration).
- Ships a no-op `StampBuilder` that proves the `package:build` wiring.
- Real generators (Channel, Controller, ManagedObject, Serializable,
  Configuration) land in subsequent releases.

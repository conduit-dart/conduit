## 8.0.0

 - **BREAKING**: MySQL connections require TLS and reject untrusted certificates by default. Explicitly pass `secure: false` only for isolated local tests.

## 7.0.0

> Note: First publish to pub.dev. Requires Dart SDK >=3.12.0.

 - **FEAT**: add conduit_mysql backend + QueryPredicate AST migration ([#267](https://github.com/conduit-dart/conduit/pull/267)).
 - **FEAT**: multi-backend test harness + connection-string dispatch ([#268](https://github.com/conduit-dart/conduit/pull/268)).
 - **REFACTOR**: lift query builders to dialect-agnostic core; wire SQLite + MySQL newQuery ([#275](https://github.com/conduit-dart/conduit/pull/275)).

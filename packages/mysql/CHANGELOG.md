## 8.0.0

 - **CHORE**: version bump to 8.0.0 to keep the workspace in lockstep. No changes in this package.

## 7.0.0

> Note: First publish to pub.dev. Requires Dart SDK >=3.12.0.

 - **FEAT**: add conduit_mysql backend + QueryPredicate AST migration ([#267](https://github.com/conduit-dart/conduit/pull/267)).
 - **FEAT**: multi-backend test harness + connection-string dispatch ([#268](https://github.com/conduit-dart/conduit/pull/268)).
 - **REFACTOR**: lift query builders to dialect-agnostic core; wire SQLite + MySQL newQuery ([#275](https://github.com/conduit-dart/conduit/pull/275)).

## 8.0.0

> Note: Security release. Breaking changes are listed in [the 8.0 migration guide](https://github.com/conduit-dart/conduit/blob/master/docs/migration/8.0.md).

 - **FEAT**(graph_neo4j): `bolt+s://` (verified TLS) and `bolt+ssc://` (self-signed TLS), plus `securityContext` ([#353](https://github.com/conduit-dart/conduit/pull/353)).
 - **FIX**(graph_neo4j): `BoltConnection.connect` listened to its socket twice and always failed. It now uses one subscription ([#353](https://github.com/conduit-dart/conduit/pull/353)).

## 7.0.0

> Note: First publish to pub.dev. Requires Dart SDK >=3.12.0 and conduit_graph 7.0.0.

 - **FEAT**: Neo4j backend for conduit_graph ([#269](https://github.com/conduit-dart/conduit/pull/269)).

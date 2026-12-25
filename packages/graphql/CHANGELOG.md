## 8.0.0

> Note: Security release. Breaking changes are listed in [the 8.0 migration guide](https://github.com/conduit-dart/conduit/blob/master/docs/migration/8.0.md).

 - **BREAKING** **SECURITY**(graphql): derived schemas no longer expose the OAuth storage entities (`_authtoken`, `_authclient`) or `omitByDefault` columns (`hashedPassword`, `salt`), including in filter and sort inputs. Use `SchemaBuilder(includeEntity:, includeAttribute:)` to choose what is exposed ([#348](https://github.com/conduit-dart/conduit/pull/348)).
 - **BREAKING**(graphql): `GraphQLController` rejects documents deeper than `maxDepth` (15) or with more than `maxFieldSelections` (1000) fields, and reports resolver exceptions as "Internal server error" unless `exposeErrorDetails`. `SqlResolverFactory.maxListResults` caps lists at 1000 ([#348](https://github.com/conduit-dart/conduit/pull/348)).

## 7.0.0

> Note: First publish to pub.dev. Requires Dart SDK >=3.12.0.

 - **FEAT**: conduit_graphql skeleton + GraphQLController (G1) ([#273](https://github.com/conduit-dart/conduit/pull/273)).
 - **FEAT**: SchemaBuilder.fromManagedDataModel + custom scalars (G2) ([#276](https://github.com/conduit-dart/conduit/pull/276)).
 - **FEAT**: SQL resolvers + dataloader (G3) ([#278](https://github.com/conduit-dart/conduit/pull/278)).

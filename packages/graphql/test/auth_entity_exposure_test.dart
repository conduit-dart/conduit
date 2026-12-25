// The OAuth 2.0 storage tables from managed_auth.dart hold live access
// tokens, refresh tokens, authorization codes and client secret hashes.
// A schema derived from a data model that includes them must not expose
// them, and must not expose the resource owner's password hash or salt.

import 'package:conduit_core/conduit_core.dart' hide SchemaBuilder;
import 'package:conduit_core/managed_auth.dart';
import 'package:conduit_graphql/conduit_graphql.dart';
import 'package:test/test.dart';

class AuthUser extends ManagedObject<_AuthUser>
    implements _AuthUser, ManagedAuthResourceOwner<_AuthUser>;

class _AuthUser extends ResourceOwnerTableDefinition {
  String? displayName;
}

void main() {
  final dataModel = ManagedDataModel([
    AuthUser,
    ManagedAuthToken,
    ManagedAuthClient,
  ]);

  test('OAuth storage entities are not exposed by default', () {
    final sdl = printSchema(SchemaBuilder().fromManagedDataModel(dataModel));
    expect(sdl, isNot(contains('ManagedAuthToken')));
    expect(sdl, isNot(contains('ManagedAuthClient')));
    expect(sdl, isNot(contains('accessToken')));
    expect(sdl, isNot(contains('refreshToken')));
    expect(sdl, isNot(contains('hashedSecret')));
  });

  test('Resource owner password hash and salt are not exposed', () {
    final schema = SchemaBuilder(
      generateFilterArgs: true,
      generateSortArgs: true,
    ).fromManagedDataModel(dataModel);
    final sdl = printSchema(SchemaBuilder().fromManagedDataModel(dataModel));
    expect(sdl, isNot(contains('hashedPassword')));
    expect(sdl, isNot(contains('salt')));
    expect(sdl, contains('displayName'));

    final list = schema.queryType!.fields.firstWhere(
      (f) => f.name == 'authUsers',
    );
    final where =
        (list.inputs.firstWhere((i) => i.name == 'where').type)
            as GraphQLInputObjectType;
    final names = where.inputFields.map((f) => f.name).toSet();
    expect(names, contains('username'));
    expect(names, isNot(contains('hashedPassword')));
    expect(names, isNot(contains('salt')));
  });

  test('isAuthStorageEntity recognises the managed_auth tables', () {
    final names = dataModel.entities
        .where(SchemaBuilder.isAuthStorageEntity)
        .map((e) => e.tableName)
        .toSet();
    expect(names, {'_authtoken', '_authclient'});
  });

  test('includeEntity can still opt in explicitly', () {
    final sdl = printSchema(
      SchemaBuilder(includeEntity: (_) => true).fromManagedDataModel(dataModel),
    );
    expect(sdl, contains('ManagedAuthToken'));
  });
}

// ManagedAuthDelegate on SQLite. DateTime columns (issueDate,
// expirationDate) used to fail to bind: the sqlite3 driver accepts only
// null/bool/num/String/List<int>.
import 'package:conduit_core/conduit_core.dart';
import 'package:conduit_core/managed_auth.dart';
import 'package:conduit_sqlite/conduit_sqlite.dart';
import 'package:test/test.dart';

class User extends ManagedObject<_User>
    implements _User, ManagedAuthResourceOwner<_User>;

class _User extends ResourceOwnerTableDefinition;

void main() {
  late ManagedContext context;
  late AuthServer auth;

  setUp(() async {
    final store = SqlitePersistentStore.memory();
    final dm = ManagedDataModel([User, ManagedAuthToken, ManagedAuthClient]);
    context = ManagedContext(dm, store);
    final builder = SchemaBuilder.toSchema(store, Schema.fromDataModel(dm));
    for (final cmd in builder.commands) {
      await store.execute(cmd);
    }
    auth = AuthServer(
      ManagedAuthDelegate<User>(context, tokenLimit: 2),
      // Cheap hashing keeps the test fast whatever the default is.
      // ignore: avoid_redundant_argument_values
      hashRounds: 1000,
    );
    await auth.addClient(
      // ignore: avoid_redundant_argument_values
      generateAPICredentialPair("app", "s3cret", hashRounds: 1000),
    );
    final salt = generateRandomSalt();
    await (Query<User>(context)
          ..values.username = "bob"
          ..values.salt = salt
          ..values.hashedPassword = auth.hashPassword("pw", salt))
        .insert();
  });

  tearDown(() => context.close());

  test("issue, verify, refresh and prune tokens", () async {
    final t1 = await auth.authenticate("bob", "pw", "app", "s3cret");
    final authz = await auth.verify(t1.accessToken);
    expect(authz.ownerID, isNotNull);

    final row = await Query<ManagedAuthToken>(context).fetchOne();
    expect(row!.expirationDate, isA<DateTime>());
    expect(row.expirationDate!.isAfter(DateTime.now()), isTrue);

    final t2 = await auth.refresh(t1.refreshToken, "app", "s3cret");
    expect((await auth.verify(t2.accessToken)).ownerID, authz.ownerID);
    expect(t2.refreshToken, isNot(t1.refreshToken));
    await expectLater(
      auth.refresh(t1.refreshToken, 'app', 's3cret'),
      throwsA(
        isA<AuthServerException>().having(
          (e) => e.reason,
          'reason',
          AuthRequestError.invalidGrant,
        ),
      ),
    );

    // tokenLimit 2: pruning compares expirationDate values.
    for (var i = 0; i < 3; i++) {
      await auth.authenticate("bob", "pw", "app", "s3cret");
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(await Query<ManagedAuthToken>(context).fetch(), hasLength(2));
  });
}

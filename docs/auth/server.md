# Creating AuthServers to Authenticate and Authorize

An `AuthServer` is a service that handles creating, verifying and refreshing authorization tokens. You create an `AuthServer` in your application channel and inject into types that deal with authorization. This types include:

* `Authorizer`: middleware controller that protects endpoint controllers from unauthorized access
* `AuthController`: endpoint controller that grants access tokens
* `AuthCodeController`: endpoint controller that grants authorization codes to be exchanged for access tokens

An `AuthServer` must persist the data it uses and creates - like client identifiers and access tokens. Storage is often performed by a database, but it can be in memory, a cache or some other medium. Because of the many different storage mediums, an `AuthServer` doesn't perform any storage itself - it relies on an instance of `AuthServerDelegate` specific to your application. This allows storage to be independent of verification logic.

## Creating Instances of AuthServer and AuthServerDelegate

`AuthServerDelegate` is an interface that an `AuthServer` uses to handle storage of client identifiers, tokens and other authorization artifacts. An `AuthServer` must be created with a concrete implementation of `AuthServerDelegate`. Conduit contains a concrete implementation of `AuthServerDelegate` that uses the ORM. It is highly recommended to use this implementation instead of implementing your own storage because it has been thoroughly tested and handles cleaning up expired data correctly.

This concrete implementation is named `ManagedAuthDelegate<T>`. It exists in a sub-package of Conduit and must be explicitly imported. Here's an example of creating an `AuthServer` and `ManagedAuthDelegate<T>`:

```dart
import 'package:conduit_core/conduit_core.dart';
import 'package:conduit_core/managed_auth.dart';

class MyApplicationChannel extends ApplicationChannel {  
  AuthServer authServer;

  @override
  Future prepare() async {
    final context = ManagedContext(...);
    final delegate = ManagedAuthDelegate<User>(context);
    authServer = AuthServer(delegate);
  }

  ...
}
```

\(Notice that `ManagedAuthDelegate` has a type argument - this will be covered in the next section.\)

While `AuthServer` has methods for handling authorization tasks, it is rarely used directly. Instead, `AuthCodeController` and `AuthController` are hooked up to routes to grant authorization tokens through your application's HTTP API. Instances of `Authorizer` secure routes in channels. All of these types invoke the appropriate methods on the `AuthServer`. Here's an example `ApplicationChannel` subclass that sets up and uses authorization:

```dart
import 'package:conduit_core/conduit_core.dart';
import 'package:conduit_core/managed_auth.dart';

class MyApplicationChannel extends ApplicationChannel {
  AuthServer authServer;
  ManagedContext context;

  @override
  Future prepare() async {
    context = ManagedContext(...);
    final delegate = ManagedAuthDelegate<User>(context);
    authServer = AuthServer(delegate);
  }

  @override
  Controller get entryPoint {
    final router = Router();

    // Set up auth token route- this grants and refresh tokens
    router.route("/auth/token").link(() => AuthController(authServer));

    // Set up auth code route- this grants temporary access codes that can be exchanged for token
    router.route("/auth/code").link(() => AuthCodeController(authServer));

    // Set up protected route
    router
      .route("/protected")
      .link(() => Authorizer.bearer(authServer))
      .link(() => ProtectedController());

    return router;
  }
}
```

For more details on authorization controllers like `AuthController`, see [Authorization Controllers](controllers.md). For more details on securing routes, see [Authorizers](authorizer.md).

## Using ManagedAuthDelegate

`ManagedAuthDelegate<T>` is a concrete implementation of `AuthServerDelegate`, providing storage of authorization tokens and clients for an `AuthServer`. Storage is accomplished by Conduit's ORM. `ManagedAuthDelegate<T>`, by default, is not part of the standard `conduit` library. To use this class, an application must import `package:conduit_core/managed_auth.dart`.

The type argument to `ManagedAuthDelegate<T>` represents the application's concept of a 'user' or 'account' - OAuth 2.0 terminology would refer to this type as a _resource owner_. A resource owner must be a `ManagedObject<T>` subclass that is specific to your application. Its table definition _must extend_ `ResourceOwnerTableDefinition` and the instance type must implement `ManagedAuthResourceOwner<T>`, where `T` is the table definition. A basic definition may look like this:

```dart
class User extends ManagedObject<_User>
    implements _User, ManagedAuthResourceOwner<_User> {
}

class _User extends ResourceOwnerTableDefinition {
  @Column(unique: true)
  String email;
}
```

By extending `ResourceOwnerTableDefinition` in the table definition, the database table has the following four columns:

* an integer primary key named `id`
* a unique string `username`
* a password hash
* a salt used to generate the password hash

A `ResourceOwnerTableDefinition` also has a `ManagedSet` of `tokens` for each token that has been granted on its behalf.

The interface `ManagedAuthResourceOwner<T>` is a requirement that ensures the type argument is both a `ManagedObject<T>` and `ResourceOwnerTableDefinition`, and serves no other purpose than to restrict `ManagedAuthDelegate<T>`'s type parameter.

This structure allows an application to declare its own 'user' type while still enforcing the needs of Conduit's OAuth 2.0 implementation.

The `managed_auth` library also declares two `ManagedObject<T>` subclasses. `ManagedAuthToken` represents instances of authorization tokens and codes, and `ManagedAuthClient` represents instances of OAuth 2.0 clients. This means that a Conduit application that uses `ManagedAuthDelegate<T>` has a minimum of three database tables: users, tokens and clients.

`ManagedAuthDelegate<T>` will delete authorization tokens and codes when they are no longer in use. This is determined by how many tokens a resource owner has and the tokens expiration dates. Once a resource owner acquires more than 40 tokens/codes, the oldest tokens/codes \(determined by expiration date\) are deleted. Effectively, the resource owner is limited to 40 tokens. This number can be changed when instantiating `ManagedAuthDelegate<T>`:

```dart
final delegate = ManagedAuthDelegate(context, tokenLimit: 20);
```

## Password hashes

`AuthServer.hashPassword` returns a self-describing PBKDF2 hash such as
`$pbkdf2-sha256$i=100000$<base64 key>`. The iteration count and hash
function are stored with the hash, so `AuthServer.verifyPassword` (and the
token endpoints) check each hash with the parameters it was made with.

New hashes use `AuthServer.hashRounds`, 100,000 by default. PBKDF2 in
conduit is pure Dart, so that costs roughly 125 ms per check in an AOT
build; checks run on a background isolate (`hashOnBackgroundIsolate`) so
they don't stall other requests. OWASP recommends 600,000 iterations for
PBKDF2-HMAC-SHA256; raise `hashRounds` if your login rate allows it.

Hashes written before conduit 8.0 are bare base64 keys with no recorded
parameters. They still verify, using `AuthServer.legacyHashRounds` (1000,
the old default; set it to whatever `hashRounds` you used before). After a
successful login, `AuthServer` asks the delegate to replace a legacy or
weaker hash through `AuthServerDelegate.updatePasswordHash`.
`ManagedAuthDelegate` implements it, so stored hashes upgrade as users log
in. A custom delegate that doesn't implement it keeps working with the old
hash.

A login for an unknown username runs the same hash check as a wrong
password, so response time doesn't reveal which usernames exist.

## Tokens at rest

`ManagedAuthDelegate<T>` stores the SHA-256 digest of every access token,
refresh token and authorization code (`hashTokenForStorage`), never the
token itself, so a copy of the `_authtoken` table does not hold usable
bearer tokens. Lookups digest the presented token. Upgrading from a
release that stored plaintext tokens invalidates existing tokens and codes:
users sign in again.

An authorization code is exchanged with a conditional update that only
matches a row that has not been exchanged yet, so of two concurrent
exchanges of one code only one succeeds.

## Configuring the Database

`ManagedAuthDelegate<T>` requires database tables for its users, tokens and clients. Use the [database command-line tool](../db/db_tools.md) on your project to generate migration scripts and execute them against a database. This tool will see the declarations for your user type, `ManagedAuthToken` and `ManagedAuthClient` and create the appropriate tables.


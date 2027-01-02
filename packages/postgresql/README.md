# conduit_postgresql

PostgreSQL (and CockroachDB) backend for the
[Conduit](https://github.com/conduit-dart/conduit) ORM: schema management,
migrations, connection pooling, transactions, and the full `Query<T>` path
over `package:postgres`.

## Install

```yaml
dependencies:
  conduit_postgresql: ^8.0.1
```

## Use

```dart
import 'package:conduit_postgresql/conduit_postgresql.dart';

final store = PostgreSQLPersistentStore.fromConnectionInfo(
  'user',
  'password',
  '127.0.0.1',
  5432,
  'mydb',
  sslMode: 'verifyFull',
);
```

`sslMode` accepts `disable`, `require`, or `verifyFull` (case-insensitive;
unknown values throw `ArgumentError`). Use `verifyFull` across networks you
don't control.

See [`doc/usage.md`](doc/usage.md) for usage details and
[`doc/cockroach.md`](doc/cockroach.md) for CockroachDB notes.
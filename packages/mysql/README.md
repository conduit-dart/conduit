# conduit_mysql

MySQL / MariaDB backend for the [Conduit](https://github.com/conduit-dart/conduit)
ORM: schema management + migrations, transactions, and a raw
`execute`/`executeQuery` path over `package:mysql_dart` (native Dart,
MySQL 5.7/8 and MariaDB 10/11).

## Install

```yaml
dependencies:
  conduit_mysql: ^8.0.1
```

## Use

Both store constructors require TLS by default. Configure a trusted server certificate. For a disposable local MySQL instance without TLS, opt out with `secure: false` (`MYSQL_ALLOW_PLAINTEXT=1` in the integration suite).

```dart
import 'package:conduit_mysql/conduit_mysql.dart';

final store = MysqlPersistentStore(
  'user', 'password', '127.0.0.1', 3306, 'mydb',
);
```

Connection-string form: `mysql://user:password@host:3306/database`
(port defaults to 3306). Parameters are positional `?` placeholders.

## Status

Published as part of the Conduit 8.0.x release. Schema management,
migrations, transactions, raw `execute`/`executeQuery`, and the ORM
`newQuery<T>` path are wired up. Known dialect gaps (no `RETURNING`,
`JSON` vs `JSONB` operators, collation-dependent case sensitivity) are
documented in [`doc/usage.md`](doc/usage.md).

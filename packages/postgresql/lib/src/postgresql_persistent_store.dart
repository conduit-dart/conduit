import 'dart:async';

import 'package:conduit_core/conduit_core.dart';
import 'package:postgres/postgres.dart';

import 'postgres_sql_dialect.dart';
import 'postgresql_query.dart';
import 'postgresql_schema_generator.dart';

extension ToSslMode on String? {
  /// Parses an SSL mode name. Null means `disable`, the default for a
  /// local database.
  ///
  /// Accepts `disable`, `require` and `verifyFull` (also `verify-full` and
  /// `verify_full`), case-insensitively. Any other value throws an
  /// [ArgumentError]: a mistyped mode used to fall back to `disable`,
  /// silently sending credentials and data unencrypted.
  ///
  /// `require` encrypts but does not check the server certificate; use
  /// `verifyFull` for connections over networks you don't control.
  SslMode toSslMode() {
    final mode = this;
    if (mode == null) return SslMode.disable;
    switch (mode.toLowerCase()) {
      case "disable":
        return SslMode.disable;
      case "require":
        return SslMode.require;
      case "verifyfull":
      case "verify-full":
      case "verify_full":
        return SslMode.verifyFull;
    }
    throw ArgumentError.value(
      mode,
      "sslMode",
      "must be one of disable, require, verifyFull",
    );
  }
}

/// The database layer responsible for carrying out [Query]s against PostgreSQL databases.
///
/// To interact with a PostgreSQL database, a [ManagedContext] must have an instance of this class.
/// Instances of this class are configured to connect to a particular PostgreSQL database.
class PostgreSQLPersistentStore extends PersistentStore
    with PostgreSQLSchemaGenerator {
  /// Creates an instance of this type from connection info.
  ///
  /// The optional [dialect] selects the SQL flavor for type mapping,
  /// parameter syntax, and DDL emission. Defaults to
  /// [PostgresSqlDialect]. Pass [CockroachSqlDialect] when targeting a
  /// CockroachDB endpoint — Cockroach is Postgres-wire-compatible at
  /// the protocol layer, but its DDL has small divergences (e.g.
  /// no `ISNULL` shorthand) that this dialect smooths over.
  new(
    this.username,
    this.password,
    this.host,
    this.port,
    this.databaseName, {
    this.timeZone = "UTC",
    this.sslMode,
    this.maxConnectionCount = 1,
    SqlDialect dialect = const PostgresSqlDialect(),
    // The lint wants `this._dialect`, but private-named optional params
    // aren't allowed in Dart; the assignment form is the idiomatic
    // alternative.
    // ignore: prefer_initializing_formals
  }) : _dialect = dialect,
       isSSLConnection = sslMode.toSslMode() != SslMode.disable;

  /// Same constructor as default constructor.
  ///
  /// Kept for backwards compatability.
  new fromConnectionInfo(
    this.username,
    this.password,
    this.host,
    this.port,
    this.databaseName, {
    this.timeZone = "UTC",
    this.sslMode,
    this.maxConnectionCount = 1,
    SqlDialect dialect = const PostgresSqlDialect(),
    // The lint wants `this._dialect`, but private-named optional params
    // aren't allowed in Dart; the assignment form is the idiomatic
    // alternative.
    // ignore: prefer_initializing_formals
  }) : _dialect = dialect,
       isSSLConnection = sslMode.toSslMode() != SslMode.disable;

  new _from(PostgreSQLPersistentStore from)
    : _dialect = from._dialect,
      isSSLConnection =
          from.isSSLConnection || from.sslMode.toSslMode() != SslMode.disable,
      username = from.username,
      password = from.password,
      host = from.host,
      port = from.port,
      databaseName = from.databaseName,
      timeZone = from.timeZone,
      sslMode = from.sslMode,
      maxConnectionCount = from.maxConnectionCount;

  factory _transactionProxy(PostgreSQLPersistentStore parent, TxSession ctx) {
    return _TransactionProxy(parent, ctx);
  }

  /// The logger used by instances of this class.
  static Logger logger = Logger("conduit");

  /// The username of the database user for the database this instance connects to.
  final String? username;

  /// The password of the database user for the database this instance connects to.
  final String? password;

  /// The host of the database this instance connects to.
  final String? host;

  /// The port of the database this instance connects to.
  final int? port;

  /// The name of the database this instance connects to.
  final String? databaseName;

  /// The time zone of the connection to the database this instance connects to.
  final String? timeZone;

  /// Whether this connection is established over SSL.
  final bool isSSLConnection;

  /// The SSL mode of the connection to the database.
  final String? sslMode;

  /// The maximum number of concurrent connections this store may open.
  ///
  /// Defaults to 1: the store maintains a single connection and queries
  /// serialize on it (the historical Conduit behavior — see
  /// `docs/CONNECTION_POOLING.md`). When greater than 1, the store fronts
  /// a connection pool of this size: queries from concurrent requests
  /// execute in parallel, and [transaction] checks out a dedicated
  /// connection per transaction.
  ///
  /// Pooled stores do not provide session affinity outside a transaction:
  /// session-scoped state (temporary tables, `SET`, advisory locks) is not
  /// meaningful, and un-awaited queries are no longer implicitly ordered.
  /// Total connections per application = isolates × [maxConnectionCount].
  final int maxConnectionCount;

  final SqlDialect _dialect;

  /// The SQL dialect this store was constructed with — controls type
  /// mapping, parameter syntax, and DDL emission. Override on the mixin
  /// so the schema generator + builders consult the injected value.
  @override
  SqlDialect get dialect => _dialect;

  /// Whether or not the underlying database connection is open.
  ///
  /// Connections are automatically opened when a query is executed, so this property should not be used
  /// under normal operation. See [getDatabaseConnection].
  bool get isConnected {
    if (isPooled) {
      return _pool != null;
    }

    if (_databaseConnection == null) {
      return false;
    }

    return _databaseConnection!.isOpen;
  }

  /// Whether this store fronts a connection pool ([maxConnectionCount] > 1).
  bool get isPooled => maxConnectionCount > 1;

  /// Amount of time to wait before connection fails to open.
  ///
  /// Defaults to 30 seconds.
  final Duration connectTimeout = const Duration(seconds: 30);

  static final Finalizer<Connection> _finalizer = Finalizer(
    (connection) => connection.close(),
  );

  static final Finalizer<Pool> _poolFinalizer = Finalizer(
    (pool) => pool.close(),
  );

  Connection? _databaseConnection;
  Completer<Connection>? _pendingConnectionCompleter;
  Pool? _pool;

  /// Retrieves the query execution context of this store.
  ///
  /// Use this property to execute raw queries on the underlying database connection.
  /// If running a transaction, this context is the transaction context.
  /// On a pooled store ([isPooled]), this is the pool itself and each
  /// statement may execute on a different pooled connection.
  Future<Session> get executionContext async {
    if (isPooled) {
      return _getPool();
    }
    return getDatabaseConnection();
  }

  /// The [SessionExecutor] transactions run against: the single connection
  /// by default, the pool when [isPooled] (each transaction then checks out
  /// its own connection).
  Future<SessionExecutor> _transactionExecutor() async {
    if (isPooled) {
      return _getPool();
    }
    return getDatabaseConnection();
  }

  Pool _getPool() {
    final existing = _pool;
    if (existing != null) {
      return existing;
    }
    final pool = getConnectionPool();
    _pool = pool;
    _poolFinalizer.attach(this, pool, detach: this);
    return pool;
  }

  /// Retrieves a connection to the database this instance connects to.
  ///
  /// If no connection exists, one will be created. A non-pooled store will
  /// have no more than one connection at a time.
  ///
  /// When executing queries, prefer to use [executionContext] instead. Failure to do so might result
  /// in issues when executing queries during a transaction.
  ///
  /// Throws [StateError] on a pooled store ([isPooled]): a raw connection's
  /// session state would not be visible to queries, which execute on
  /// arbitrary pooled connections.
  Future<Connection> getDatabaseConnection() async {
    if (isPooled) {
      throw StateError(
        "getDatabaseConnection() is unavailable on a pooled "
        "PostgreSQLPersistentStore (maxConnectionCount: $maxConnectionCount). "
        "Use executionContext, or construct the store with "
        "maxConnectionCount: 1.",
      );
    }
    if (_databaseConnection == null || !_databaseConnection!.isOpen) {
      if (_pendingConnectionCompleter == null) {
        _pendingConnectionCompleter = Completer<Connection>();

        _connect()
            .timeout(connectTimeout)
            .then((conn) {
              _databaseConnection = conn;
              _pendingConnectionCompleter!.complete(_databaseConnection);
              _pendingConnectionCompleter = null;
              _finalizer.attach(this, _databaseConnection!, detach: this);
            })
            .catchError((e) {
              _pendingConnectionCompleter!.completeError(
                QueryException.transport(
                  "unable to connect to database",
                  underlyingException: e,
                ),
              );
              _pendingConnectionCompleter = null;
            });
      }

      return _pendingConnectionCompleter!.future;
    }

    return _databaseConnection!;
  }

  @override
  Query<T> newQuery<T extends ManagedObject>(
    ManagedContext context,
    ManagedEntity entity, {
    T? values,
  }) {
    final query = PostgresQuery<T>.withEntity(context, entity);
    if (values != null) {
      query.values = values;
    }
    return query;
  }

  @override
  Future<dynamic> execute(
    String sql, {
    Map<String, dynamic>? substitutionValues,
    Duration? timeout,
  }) async {
    timeout ??= const Duration(seconds: 30);
    final now = DateTime.now().toUtc();
    final dbConnection = await executionContext;
    try {
      final rows = await dbConnection.execute(
        Sql.named(sql),
        parameters: substitutionValues,
        timeout: timeout,
        queryMode: QueryMode.extended,
      );

      final mappedRows = rows.map((row) => row.toList()).toList();
      logger.finest(
        () =>
            "Query:execute (${DateTime.now().toUtc().difference(now).inMilliseconds}ms) $sql -> $mappedRows",
      );
      return mappedRows;
    } on ServerException catch (e) {
      final interpreted = _interpretException(e);
      if (interpreted != null) {
        throw interpreted;
      }

      rethrow;
    }
  }

  @override
  Future close() async {
    await _databaseConnection?.close();
    _finalizer.detach(this);
    _databaseConnection = null;

    final pool = _pool;
    if (pool != null) {
      _pool = null;
      _poolFinalizer.detach(this);
      await pool.close();
    }
  }

  @override
  Future<T> transaction<T>(
    ManagedContext transactionContext,
    Future<T> Function(ManagedContext transaction) transactionBlock,
  ) async {
    final SessionExecutor executor = await _transactionExecutor();

    try {
      return await executor.runTx((dbTransactionContext) async {
        transactionContext.persistentStore =
            PostgreSQLPersistentStore._transactionProxy(
              this,
              dbTransactionContext,
            );

        try {
          return await transactionBlock(transactionContext);
        } on Rollback {
          // User triggered a manual rollback.
          // The documented method of checking the return value from this method
          // does not work.
          await dbTransactionContext.rollback();
          rethrow;
        }
      });
    } on ServerException catch (e) {
      final interpreted = _interpretException(e);
      if (interpreted != null) {
        throw interpreted;
      }

      rethrow;
    }
  }

  @override
  Future<int> get schemaVersion async {
    try {
      final values = await execute(
        "SELECT versionNumber, dateOfUpgrade FROM $versionTableName ORDER BY dateOfUpgrade ASC",
      ) as List<List<dynamic>>;
      if (values.isEmpty) {
        return 0;
      }

      final version = await values.last.first;
      return version as int;
    } on ServerException catch (e) {
      if (e.code == PostgreSQLErrorCode.undefinedTable) {
        return 0;
      }
      rethrow;
    }
  }

  @override
  Future<Schema> upgrade(
    Schema fromSchema,
    List<Migration> withMigrations, {
    bool temporary = false,
  }) async {
    final SessionExecutor executor = await _transactionExecutor();

    var schema = fromSchema;

    await executor.runTx((ctx) async {
      final transactionStore = PostgreSQLPersistentStore._transactionProxy(
        this,
        ctx,
      );
      await _createVersionTableIfNecessary(ctx, temporary);

      withMigrations.sort((m1, m2) => m1.version!.compareTo(m2.version!));

      for (final migration in withMigrations) {
        migration.database = SchemaBuilder(
          transactionStore,
          schema,
          isTemporary: temporary,
        );
        migration.database.store = transactionStore;

        final existingVersionRows = await ctx.execute(
          Sql.named(
            "SELECT versionNumber, dateOfUpgrade FROM $versionTableName WHERE versionNumber >= @v:int4",
          ),
          parameters: {"v": migration.version},
          queryMode: QueryMode.extended,
        );
        if (existingVersionRows.isNotEmpty) {
          final date = existingVersionRows.first.last;
          throw MigrationException(
            "Trying to upgrade database to version ${migration.version}, but that migration has already been performed on $date.",
          );
        }

        logger.info("Applying migration version ${migration.version}...");
        await migration.upgrade();

        for (final cmd in migration.database.commands) {
          logger.info("\t$cmd");
          await ctx.execute(cmd);
        }

        logger.info(
          "Seeding data from migration version ${migration.version}...",
        );
        await migration.seed();

        await ctx.execute(
          "INSERT INTO $versionTableName (versionNumber, dateOfUpgrade) VALUES (${migration.version}, '${DateTime.now().toUtc().toIso8601String()}')",
        );

        logger.info(
          "Applied schema version ${migration.version} successfully.",
        );

        schema = migration.currentSchema;
      }
    });

    return schema;
  }

  @override
  Future<dynamic> executeQuery(
    String formatString,
    Map<String, dynamic>? values,
    int timeoutInSeconds, {
    PersistentStoreQueryReturnType? returnType =
        PersistentStoreQueryReturnType.rows,
  }) async {
    final now = DateTime.now().toUtc();
    try {
      final dbConnection = await executionContext;
      final Result results = await dbConnection.execute(
        Sql.named(formatString),
        parameters: values,
        timeout: Duration(seconds: timeoutInSeconds),
        queryMode: QueryMode.extended,
      );

      logger.fine(
        () =>
            "Query (${DateTime.now().toUtc().difference(now).inMilliseconds}ms) $formatString Substitutes: ${values ?? "{}"} -> $results",
      );

      return returnType == PersistentStoreQueryReturnType.rows
          ? results
          : results.affectedRows;
    } on TimeoutException catch (e) {
      throw QueryException.transport(
        "timed out connection to database",
        underlyingException: e,
      );
    } on ServerException catch (e) {
      logger.fine(
        () =>
            "Query (${DateTime.now().toUtc().difference(now).inMilliseconds}ms) $formatString $values",
      );
      logger.warning(e.toString);
      final interpreted = _interpretException(e);
      if (interpreted != null) {
        throw interpreted;
      }
      rethrow;
    } on PgException catch (e) {
      throw QueryException.transport(e.message, underlyingException: e);
    }
  }

  QueryException<ServerException>? _interpretException(
    ServerException exception,
  ) {
    switch (exception.code) {
      case PostgreSQLErrorCode.uniqueViolation:
        return QueryException.conflict("entity_already_exists", [
          "${exception.tableName}.${exception.columnName}",
        ], underlyingException: exception);
      case PostgreSQLErrorCode.notNullViolation:
        return QueryException.input("non_null_violation", [
          "${exception.tableName}.${exception.columnName}",
        ], underlyingException: exception);
      case PostgreSQLErrorCode.foreignKeyViolation:
        return QueryException.input("foreign_key_violation", [
          "${exception.tableName}.${exception.columnName}",
        ], underlyingException: exception);
    }

    return null;
  }

  Future _createVersionTableIfNecessary(
    TxSession context,
    bool temporary,
  ) async {
    final table = versionTable;
    final commands = createTable(table, isTemporary: temporary);
    final exists = await context.execute(
      Sql.named(dialect.tableExistsQuery()),
      parameters: {"tableName": table.name},
      queryMode: QueryMode.extended,
    );

    if (exists.first.first != null) {
      return;
    }

    logger.info("Initializating database...");
    for (final cmd in commands) {
      logger.info("\t$cmd");
      await context.execute(cmd);
    }
  }

  Future<Connection> _connect() {
    logger.info("PostgreSQL connecting, $username@$host:$port/$databaseName.");
    return Connection.open(
      Endpoint(
        host: host!,
        database: databaseName!,
        port: port!,
        username: username,
        password: password,
      ),
      settings: ConnectionSettings(
        timeZone: timeZone,
        sslMode: sslMode.toSslMode(),
        ignoreSuperfluousParameters: true,
      ),
    );
  }

  /// Builds a [Pool] against this store's endpoint, sized to
  /// [maxConnectionCount]. Pooled stores ([isPooled]) create and reuse one
  /// of these lazily; calling this directly always constructs a new pool.
  Pool getConnectionPool() {
    final settings = PoolSettings(
      maxConnectionCount: maxConnectionCount,
      queryTimeout: const Duration(minutes: 10),
      connectTimeout: const Duration(seconds: 30),
      timeZone: timeZone,
      sslMode: sslMode.toSslMode(),
      ignoreSuperfluousParameters: true,
    );
    final endpoints = [
      Endpoint(
        host: host!,
        database: databaseName!,
        port: port!,
        username: username,
        password: password,
      ),
    ];
    final pool = Pool.withEndpoints(endpoints, settings: settings);
    return pool;
  }
}

/// Commonly used error codes from PostgreSQL.
///
/// When a [QueryException.underlyingException] is a [PostgreSQLException], this [PostgreSQLException.code]
/// value may be one of the static properties declared in this class.
class PostgreSQLErrorCode {
  static const String duplicateTable = "42P07";
  static const String undefinedTable = "42P01";
  static const String undefinedColumn = "42703";
  static const String uniqueViolation = "23505";
  static const String notNullViolation = "23502";
  static const String foreignKeyViolation = "23503";
}

class _TransactionProxy extends PostgreSQLPersistentStore {
  new(this.parent, this.context) : super._from(parent);

  final PostgreSQLPersistentStore parent;
  final TxSession context;

  @override
  Future<Session> get executionContext async => context;

  // A (mis)use of the transaction context to start another transaction
  // must not mint a second pool on this proxy instance — share the owning
  // store's pool. Non-pooled stores keep the legacy behavior (a
  // proxy-local connection running an independent transaction).
  @override
  Future<SessionExecutor> _transactionExecutor() {
    if (isPooled) {
      return parent._transactionExecutor();
    }
    return super._transactionExecutor();
  }
}

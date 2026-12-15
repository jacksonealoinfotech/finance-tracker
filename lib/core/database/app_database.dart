import 'dart:async';

import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/database/database_migrations.dart';
import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart' hide DatabaseException;

/// Owns the app's only SQLite connection.
///
/// Registered as a singleton in dependency injection. Only repositories and
/// data sources may use it; never a screen or a Bloc.
class AppDatabase {
  /// [factory], [databasePath] and [migrations] are for tests.
  AppDatabase({
    DatabaseFactory? factory,
    String? databasePath,
    DatabaseMigrations migrations = const DatabaseMigrations(),
  }) : _factory = factory,
       _databasePath = databasePath,
       _migrations = migrations;

  static const fileName = 'personal_finance.db';

  final DatabaseFactory? _factory;
  final String? _databasePath;
  final DatabaseMigrations _migrations;

  final _changes = StreamController<void>.broadcast();

  Future<Database>? _connection;

  /// Emits after every saved [transaction], so that open screens can reload.
  Stream<void> get changes => _changes.stream;

  /// Opens the database and creates or upgrades its tables. Throws a
  /// [DatabaseException] on failure; calling it again then retries.
  Future<void> initialize() => connection;

  /// The open connection. Opens it on first use; simultaneous callers share it.
  Future<Database> get connection =>
      // Starts in a microtask, so that a failure in _open always happens after
      // _connection is set here and can clear it.
      _connection ??= Future.microtask(_open);

  /// Runs [action] so that either all of its changes are saved or none.
  ///
  /// Use this for every write, even a single one: it also reports [changes].
  ///
  /// Use only the given transaction inside [action]: using [connection] there
  /// would wait forever.
  Future<T> transaction<T>(Future<T> Function(Transaction txn) action) async {
    final result = await (await connection).transaction(action);
    _changes.add(null);
    return result;
  }

  /// Reports [changes] for something that is stored elsewhere but decides what
  /// is read here, such as the currency of the user.
  void notifyChanged() => _changes.add(null);

  /// Deletes all user data permanently and restores the default categories.
  Future<void> wipeAllData() => transaction((txn) async {
    // Occurrences and transactions refer to each other, so check the foreign
    // keys once at the end instead of after each table.
    await txn.execute('PRAGMA defer_foreign_keys = ON');
    for (final table in Tables.all) {
      await txn.delete(table);
    }
    await SeedData.insertDefaultCategories(txn);
  });

  int get latestVersion => _migrations.latestVersion;

  /// Another database file with the same tables, for backups. Close it after
  /// use. This database stays the only one that holds the user's records.
  AppDatabase at(String path) => AppDatabase(
    factory: _factory,
    databasePath: path,
    migrations: _migrations,
  );

  /// Opens the file at [path] as it is, without creating or upgrading tables.
  Future<Database> openReadOnly(String path) =>
      (_factory ?? databaseFactory).openDatabase(
        path,
        options: OpenDatabaseOptions(readOnly: true, singleInstance: false),
      );

  Future<void> close() async {
    final connection = _connection;
    _connection = null;
    await (await connection)?.close();
  }

  Future<Database> _open() async {
    try {
      final factory = _factory ?? databaseFactory;
      return await factory.openDatabase(
        _databasePath ?? path.join(await factory.getDatabasesPath(), fileName),
        options: OpenDatabaseOptions(
          version: _migrations.latestVersion,
          onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
          onCreate: _migrations.onCreate,
          onUpgrade: _migrations.onUpgrade,
          onDowngrade: _migrations.onDowngrade,
        ),
      );
    } catch (error, stackTrace) {
      // Forget the failed attempt so that the next call tries again. The file
      // is never deleted: it holds the user's records.
      _connection = null;
      Error.throwWithStackTrace(
        DatabaseException(
          message: 'Your data could not be opened.',
          code: DatabaseErrorCodes.openFailed,
          cause: error,
        ),
        stackTrace,
      );
    }
  }
}

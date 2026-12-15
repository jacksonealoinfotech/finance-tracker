import 'package:collection/collection.dart';
import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:finanace_tracker/features/backup/domain/backup.dart';
import 'package:finanace_tracker/features/backup/domain/backup_repository.dart';
import 'package:finanace_tracker/features/profile/data/user_profile_json.dart';
import 'package:finanace_tracker/features/profile/domain/user_profile.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:injectable/injectable.dart';
import 'package:sqflite/sqflite.dart';

/// All rows of the app, by table name.
typedef DatabaseContent = Map<String, List<Row>>;

/// Reads and writes backup files.
///
/// A backup is a normal database of the app with one more table, which says
/// what it is. So an old backup is upgraded by the same migrations as the app.
@lazySingleton
class BackupLocalDataSource {
  const BackupLocalDataSource();

  static const _infoTable = 'backup_info';

  /// Marks a file as a backup of this app. Never change it.
  static const _marker = 'personal-finance-backup';

  static const _rowsPerBatch = 500;

  /// Whether the user added anything; nothing works without an account.
  Future<bool> hasRecords(AppDatabase live) async {
    final db = await live.connection;
    return (await db.query(Tables.accounts, limit: 1)).isNotEmpty;
  }

  /// Creates a backup of [live] at [path], where no file may exist yet.
  Future<void> write(
    AppDatabase live,
    String path, {
    required DateTime createdAt,
    required UserProfile? profile,
  }) async {
    // In one transaction, so that no change can happen between two tables.
    final content = await (await live.connection).transaction(
      (txn) => readContent(txn, txn),
    );
    final file = live.at(path);
    try {
      await file.transaction((txn) async {
        await replaceContent(txn, content);
        await txn.execute('''
          CREATE TABLE $_infoTable (
            marker TEXT NOT NULL,
            created_at TEXT NOT NULL,
            profile TEXT
          )
          ''');
        await txn.insert(_infoTable, {
          'marker': _marker,
          'created_at': createdAt.toUtc().toIso8601String(),
          'profile': profile == null ? null : UserProfileJson.encode(profile),
        });
      });
    } finally {
      await file.close();
    }
  }

  /// Checks the backup at [path], upgrades it to the current version and
  /// returns what is in it. This changes the file, so pass a copy.
  ///
  /// Throws a [ValidationException] when it cannot be restored.
  Future<(BackupSummary, DatabaseContent)> read(
    AppDatabase live,
    String path,
  ) async {
    final (createdAt, profile) = await _readInfo(live, path);

    final file = live.at(path);
    try {
      final db = await file.connection;
      final check = await db.rawQuery('PRAGMA integrity_check');
      if (check.length != 1 || check.single.values.first != 'ok') {
        throw _damaged(check);
      }
      await _checkLinks(db);
      final content = await readContent(db, await live.connection);
      final summary = BackupSummary(
        createdAt: createdAt,
        accountCount: content[Tables.accounts]!.length,
        transactionCount: content[Tables.transactions]!
            .where(
              (row) =>
                  row['deleted_at'] == null &&
                  (row['type'] != 'transfer' ||
                      row['transfer_direction'] != 'in'),
            )
            .length,
        profile: profile,
      );
      return (summary, content);
    } on ValidationException {
      rethrow;
    } on Exception catch (error) {
      throw _damaged(error);
    } finally {
      await file.close();
    }
  }

  /// Reads every table of [db], with the columns that [schema] has. Leaves out
  /// the settings that belong to one phone.
  ///
  /// The names come from the app's own database, never from a backup file:
  /// they become part of SQL statements.
  Future<DatabaseContent> readContent(
    DatabaseExecutor db,
    DatabaseExecutor schema,
  ) async {
    final content = <String, List<Row>>{};
    for (final table in Tables.all) {
      final columns = await schema.rawQuery('PRAGMA table_info($table)');
      content[table] = await db.query(
        table,
        columns: [for (final column in columns) column['name']! as String],
      );
    }
    content[Tables.appSettings] = [
      for (final row in content[Tables.appSettings]!)
        if (!SettingKeys.onThisPhone.contains(row['setting_key'])) row,
    ];
    return content;
  }

  /// Deletes everything except the settings of this phone, and adds [content]
  /// instead. Throws when the records do not fit together, and the transaction
  /// then changes nothing.
  Future<void> replaceContent(Transaction txn, DatabaseContent content) async {
    // Tables refer to each other, so check the links once at the end.
    await txn.execute('PRAGMA defer_foreign_keys = ON');
    for (final table in Tables.all) {
      if (table == Tables.appSettings) {
        const keys = SettingKeys.onThisPhone;
        await txn.delete(
          table,
          where: 'setting_key NOT IN (${keys.map((_) => '?').join(', ')})',
          whereArgs: keys.toList(),
        );
      } else {
        await txn.delete(table);
      }
    }
    for (final table in Tables.all) {
      for (final rows in content[table]!.slices(_rowsPerBatch)) {
        final batch = txn.batch();
        for (final row in rows) {
          batch.insert(table, row);
        }
        await batch.commit(noResult: true);
      }
    }
    // Before the commit: sqflite cannot recover when the commit itself fails.
    await _checkLinks(txn);
  }

  Future<void> _checkLinks(DatabaseExecutor db) async {
    final broken = await db.rawQuery('PRAGMA foreign_key_check');
    if (broken.isNotEmpty) throw _damaged(broken.first);
  }

  /// Reads what the file says about itself, before anything else is done.
  Future<(DateTime, UserProfile?)> _readInfo(
    AppDatabase live,
    String path,
  ) async {
    Database? db;
    try {
      db = await live.openReadOnly(path);
      final isBackup = (await db.query(
        'sqlite_master',
        where: "type = 'table' AND name = ?",
        whereArgs: [_infoTable],
      )).isNotEmpty;
      if (!isBackup) throw _notABackup();

      final info = (await db.query(_infoTable)).firstOrNull;
      if (info?['marker'] != _marker) throw _notABackup();
      if (await db.getVersion() > live.latestVersion) {
        throw const ValidationException(
          message:
              'This backup is from a newer version of the app. '
              'Update the app first.',
          code: BackupErrorCodes.newerVersion,
        );
      }
      return (
        DateTime.parse(info!['created_at']! as String),
        UserProfileJson.decode(info['profile'] as String?),
      );
    } on ValidationException {
      rethrow;
    } on Object catch (error) {
      throw _damaged(error);
    } finally {
      await db?.close();
    }
  }

  static ValidationException _notABackup() => const ValidationException(
    message: 'This file is not a backup of this app.',
    code: BackupErrorCodes.notABackup,
  );

  static ValidationException _damaged(Object? cause) => ValidationException(
    message: 'This backup is damaged and cannot be restored.',
    code: BackupErrorCodes.damaged,
    cause: cause,
  );
}

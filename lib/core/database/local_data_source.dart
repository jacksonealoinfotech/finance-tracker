import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:sqflite/sqflite.dart' hide DatabaseException;
import 'package:sqflite/sqflite.dart' as sqflite show DatabaseException;
import 'package:uuid/uuid.dart';

/// Values of one table row, by column name.
typedef Row = Map<String, Object?>;

/// The current time for `*_at` columns: UTC, always with milliseconds, so that
/// the stored text sorts correctly.
String utcTimestamp() => DateTime.fromMillisecondsSinceEpoch(
  DateTime.now().millisecondsSinceEpoch,
  isUtc: true,
).toIso8601String();

/// Trims optional text and stores blank input as NULL.
String? optionalText(String? text) {
  final trimmed = text?.trim() ?? '';
  return trimmed.isEmpty ? null : trimmed;
}

CalendarDate? optionalDate(Object? value) =>
    value == null ? null : CalendarDate.parse(value as String);

/// Creates the id for a new row.
String newId() => const Uuid().v4();

/// Common SQL for one table. Features extend it with their own queries.
///
/// Every method takes the connection or transaction to use, so a repository
/// can combine several data sources in one transaction.
abstract class LocalDataSource<T> {
  const LocalDataSource(this.table);

  final String table;

  T fromRow(Row row);

  /// Timestamps to fill in for a new row. Override for tables without both.
  List<String> get insertTimestamps => const ['created_at', 'updated_at'];

  Future<T?> findById(DatabaseExecutor db, String id) async {
    final rows = await db.query(table, where: 'id = ?', whereArgs: [id]);
    return rows.isEmpty ? null : fromRow(rows.first);
  }

  /// Throws a [NotFoundException] when the row does not exist.
  Future<T> getById(DatabaseExecutor db, String id) async =>
      await findById(db, id) ?? (throw const NotFoundException());

  Future<List<T>> find(
    DatabaseExecutor db, {
    String? where,
    List<Object?>? whereArgs,
    String? orderBy,
    int? limit,
    int? offset,
  }) async {
    final rows = await db.query(
      table,
      where: where,
      whereArgs: whereArgs,
      orderBy: orderBy,
      limit: limit,
      offset: offset,
    );
    return rows.map(fromRow).toList();
  }

  /// Adds a row with a new id and timestamps, and returns the id.
  Future<String> insert(DatabaseExecutor db, Row values) async {
    final id = newId();
    final now = utcTimestamp();
    await db.insert(table, {
      ...values,
      'id': id,
      for (final column in insertTimestamps) column: now,
    });
    return id;
  }

  /// Changes one row. Throws a [NotFoundException] when it does not exist.
  Future<void> update(DatabaseExecutor db, String id, Row values) async {
    final changed = await db.update(
      table,
      {...values, 'updated_at': utcTimestamp()},
      where: 'id = ?',
      whereArgs: [id],
    );
    if (changed == 0) throw const NotFoundException();
  }

  /// Deletes one row for good. Refuses when other records use it.
  Future<void> delete(DatabaseExecutor db, String id) async {
    try {
      final deleted = await db.delete(table, where: 'id = ?', whereArgs: [id]);
      if (deleted == 0) throw const NotFoundException();
    } on sqflite.DatabaseException catch (error) {
      if (!isForeignKeyError(error)) rethrow;
      throw ValidationException(
        message: 'This is used by other records. Deactivate it instead.',
        code: DatabaseErrorCodes.linkedRecord,
        cause: error,
      );
    }
  }
}

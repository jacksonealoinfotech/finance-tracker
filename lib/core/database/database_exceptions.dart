import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:finanace_tracker/core/error/error_mapper.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

/// Error codes of database failures, for code that needs to tell them apart.
abstract final class DatabaseErrorCodes {
  static const openFailed = 'DATABASE_OPEN_FAILED';
  static const duplicate = 'DATABASE_DUPLICATE';
  static const linkedRecord = 'DATABASE_LINKED_RECORD';
  static const invalidValue = 'DATABASE_INVALID_VALUE';
}

/// Runs a repository operation and turns anything it throws into a failure.
Future<Result<T>> databaseCall<T>(Future<T> Function() call) => safeCall(
  call,
  customMapper: (error, stackTrace) =>
      ErrorMapper.toFailure(translateDatabaseError(error), stackTrace),
);

/// Replaces sqflite errors with app exceptions that have a clear message.
/// Other errors are returned unchanged.
Object translateDatabaseError(Object error) {
  if (error is! sqflite.DatabaseException) return error;

  if (error.isUniqueConstraintError()) {
    return ValidationException(
      message: 'This already exists.',
      code: DatabaseErrorCodes.duplicate,
      cause: error,
    );
  }
  if (isForeignKeyError(error)) {
    return ValidationException(
      message: 'This does not match a linked record.',
      code: DatabaseErrorCodes.linkedRecord,
      cause: error,
    );
  }
  if (error.isNotNullConstraintError() ||
      error.toString().contains('CHECK constraint failed')) {
    return ValidationException(
      message: 'Some of the values are not valid.',
      code: DatabaseErrorCodes.invalidValue,
      cause: error,
    );
  }
  return DatabaseException(cause: error);
}

bool isForeignKeyError(sqflite.DatabaseException error) =>
    error.toString().contains('FOREIGN KEY constraint failed');

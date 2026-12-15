import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:collection/collection.dart';
import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/backup/data/backup_folders.dart';
import 'package:finanace_tracker/features/backup/data/backup_local_data_source.dart';
import 'package:finanace_tracker/features/backup/domain/backup.dart';
import 'package:finanace_tracker/features/backup/domain/backup_repository.dart';
import 'package:finanace_tracker/features/profile/domain/profile_repository.dart';
import 'package:finanace_tracker/features/profile/domain/user_profile.dart';
import 'package:finanace_tracker/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:injectable/injectable.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as path;

@LazySingleton(as: BackupRepository)
class BackupRepositoryImpl implements BackupRepository {
  BackupRepositoryImpl(
    this._database,
    this._backups,
    this._settings,
    this._profiles,
    this._folders,
  );

  static const _undoFileName = 'before_restore.db';

  /// What every SQLite file starts with.
  static final Uint8List _sqliteHeader = ascii.encode('SQLite format 3\u0000');

  final AppDatabase _database;
  final BackupLocalDataSource _backups;
  final SettingsLocalDataSource _settings;
  final ProfileRepository _profiles;
  final BackupFolders _folders;

  @override
  Stream<void> get changes => _database.changes;

  @override
  Future<Result<BackupStatus>> getStatus() => databaseCall(() async {
    final settings = await _settings.getAll(await _database.connection);
    final undoFile = await _undoFile;
    return BackupStatus(
      lastBackupAt: DateTime.tryParse(settings[SettingKeys.lastBackupAt] ?? ''),
      undoDate: undoFile.existsSync() ? undoFile.lastModifiedSync() : null,
    );
  });

  @override
  Future<Result<BackupFile>> createBackup() => databaseCall(
    () => _withTemporaryFile((file) async {
      final now = DateTime.now();
      await _backups.write(
        _database,
        file.path,
        createdAt: now,
        profile: _profiles.getProfile(),
      );
      final time = DateFormat('yyyy-MM-dd_HHmm', 'en_US').format(now);
      return (
        name: 'finance_backup_$time.db',
        createdAt: now,
        bytes: await file.readAsBytes(),
      );
    }),
  );

  @override
  Future<Result<void>> markSaved(BackupFile file) => databaseCall(
    () => _database.transaction(
      (txn) => _settings.save(
        txn,
        SettingKeys.lastBackupAt,
        file.createdAt.toUtc().toIso8601String(),
      ),
    ),
  );

  @override
  Future<Result<BackupSummary>> inspect(Uint8List bytes) =>
      databaseCall(() async => (await _read(bytes)).$1);

  @override
  Future<Result<UserProfile?>> restore(Uint8List bytes) =>
      databaseCall(() async {
        final (summary, content) = await _read(bytes);
        // On a new phone there is nothing worth going back to.
        final isNewPhone =
            _profiles.getProfile() == null &&
            !await _backups.hasRecords(_database);
        final undoCopy = isNewPhone ? null : await _createUndoCopy();
        try {
          await _database.transaction((txn) async {
            await _backups.replaceContent(txn, content);
            // The data is now the same as in this backup.
            await _settings.save(
              txn,
              SettingKeys.lastBackupAt,
              summary.createdAt.toIso8601String(),
            );
          });
        } on Object {
          await undoCopy?.delete();
          rethrow;
        }
        // Only now, so that a failed restore keeps the copy of the earlier one.
        if (undoCopy == null) {
          await deleteUndoCopy();
        } else {
          await undoCopy.rename((await _undoFile).path);
        }
        return summary.profile;
      });

  @override
  Future<Result<UserProfile?>> undoRestore() => databaseCall(() async {
    final undoFile = await _undoFile;
    if (!undoFile.existsSync()) throw const NotFoundException();
    final (summary, content) = await _read(await undoFile.readAsBytes());
    await _database.transaction((txn) => _backups.replaceContent(txn, content));
    await deleteUndoCopy();
    return summary.profile;
  });

  @override
  Future<void> deleteUndoCopy() async {
    final file = await _undoFile;
    if (file.existsSync()) await file.delete();
  }

  Future<File> get _undoFile async =>
      File(path.join((await _folders.permanent).path, _undoFileName));

  /// Copies the current data next to the undo file, without replacing it.
  Future<File> _createUndoCopy() => _withTemporaryFile((file) async {
    await _backups.write(
      _database,
      file.path,
      createdAt: DateTime.now(),
      profile: _profiles.getProfile(),
    );
    final undoFile = await _undoFile;
    await undoFile.parent.create(recursive: true);
    // Only the finished file: SQLite may leave others next to the first one.
    return file.copy('${undoFile.path}.new');
  });

  Future<(BackupSummary, DatabaseContent)> _read(Uint8List bytes) async {
    final start = bytes.take(_sqliteHeader.length).toList();
    if (!const ListEquality<int>().equals(start, _sqliteHeader)) {
      throw const ValidationException(
        message: 'This file is not a backup of this app.',
        code: BackupErrorCodes.notABackup,
      );
    }
    return _withTemporaryFile((file) async {
      await file.writeAsBytes(bytes, flush: true);
      return _backups.read(_database, file.path);
    });
  }

  /// Gives [action] the path of a new file, and deletes it afterwards.
  Future<T> _withTemporaryFile<T>(Future<T> Function(File file) action) async {
    final folder = await (await _folders.temporary).createTemp('backup');
    try {
      return await action(File(path.join(folder.path, 'backup.db')));
    } finally {
      await folder.delete(recursive: true);
    }
  }
}

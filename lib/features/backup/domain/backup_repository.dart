import 'dart:typed_data';

import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/backup/domain/backup.dart';
import 'package:finanace_tracker/features/profile/domain/user_profile.dart';

/// Error codes of files that cannot be restored.
abstract final class BackupErrorCodes {
  static const notABackup = 'BACKUP_NOT_A_BACKUP';
  static const damaged = 'BACKUP_DAMAGED';
  static const newerVersion = 'BACKUP_NEWER_VERSION';
}

abstract interface class BackupRepository {
  /// Larger files are not opened.
  static const int maxFileSize = 200 * 1024 * 1024;

  Stream<void> get changes;

  Future<Result<BackupStatus>> getStatus();

  /// Copies all data into a new file. Call [markSaved] once the user has it.
  Future<Result<BackupFile>> createBackup();

  Future<Result<void>> markSaved(BackupFile file);

  /// Checks that the file can be restored, without changing anything.
  Future<Result<BackupSummary>> inspect(Uint8List bytes);

  /// Replaces all data with the backup, or changes nothing when it fails.
  ///
  /// Keeps a copy of the replaced data for [undoRestore]. Returns the profile
  /// from the backup, which the caller has to save.
  Future<Result<UserProfile?>> restore(Uint8List bytes);

  /// Brings back the data from before the last restore. Returns its profile.
  Future<Result<UserProfile?>> undoRestore();

  /// Deletes the copy that [undoRestore] needs.
  Future<void> deleteUndoCopy();
}

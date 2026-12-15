import 'dart:typed_data';

import 'package:finanace_tracker/core/notifications/notification_service.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/services/files/file_picker_service.dart';
import 'package:finanace_tracker/features/backup/domain/backup.dart';
import 'package:finanace_tracker/features/backup/domain/backup_repository.dart';
import 'package:finanace_tracker/features/profile/domain/user_profile.dart';
import 'package:finanace_tracker/features/profile/presentation/profile_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// A chosen backup file that can be restored.
typedef ChosenBackup = ({Uint8List bytes, BackupSummary summary});

@injectable
class BackupCubit extends LoadCubit<BackupStatus> {
  BackupCubit(this._backups, this._files, this._profile, this._notifications)
    : super(_backups.changes);

  final BackupRepository _backups;
  final FilePickerService _files;
  final ProfileCubit _profile;
  final NotificationService _notifications;

  /// Whether the app has data that a restore would replace.
  bool get hasData => _profile.state != null;

  @override
  Future<Result<BackupStatus>> fetch() => _backups.getStatus();

  /// Whether a backup was saved; `false` when the user cancelled.
  Future<Result<bool>> saveBackup() async {
    switch (await _backups.createBackup()) {
      case FailureResult(:final failure):
        return Result.failure(failure);
      case Success(data: final file):
        final saved = await safeCall(
          () => _files.save(name: file.name, bytes: file.bytes),
        );
        if (saved.getOrNull() ?? false) await _backups.markSaved(file);
        return saved;
    }
  }

  /// Lets the user choose a file and checks it; `null` when they cancelled.
  Future<Result<ChosenBackup?>> chooseBackup() async {
    switch (await safeCall(
      () => _files.open(maxBytes: BackupRepository.maxFileSize),
    )) {
      case FailureResult(:final failure):
        return Result.failure(failure);
      case Success(data: null):
        return const Result.success(null);
      case Success(data: final bytes?):
        return (await _backups.inspect(bytes))
            .map((summary) => (bytes: bytes, summary: summary));
    }
  }

  Future<Result<void>> restore(ChosenBackup backup) async {
    final isNewPhone = !hasData;
    final result = await _useProfile(await _backups.restore(backup.bytes));
    // The reminders in the backup need it.
    if (result.isSuccess && isNewPhone) {
      await _notifications.requestPermission();
    }
    return result;
  }

  Future<Result<void>> undoRestore() async =>
      _useProfile(await _backups.undoRestore());

  Future<Result<void>> _useProfile(Result<UserProfile?> restored) async =>
      switch (restored) {
        FailureResult(:final failure) => Result.failure(failure),
        Success(data: null) => const Result.success(null),
        Success(data: final profile?) => await _profile.save(profile),
      };
}

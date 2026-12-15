import 'dart:typed_data';

import 'package:finanace_tracker/features/profile/domain/user_profile.dart';

/// A complete copy of the user's data, as a file that the user can keep.
typedef BackupFile = ({String name, DateTime createdAt, Uint8List bytes});

/// What a backup contains, to show before restoring it.
class BackupSummary {
  const BackupSummary({
    required this.createdAt,
    required this.accountCount,
    required this.transactionCount,
    this.profile,
  });

  final DateTime createdAt;
  final int accountCount;

  /// Without deleted ones; a transfer counts as one.
  final int transactionCount;
  final UserProfile? profile;
}

class BackupStatus {
  const BackupStatus({this.lastBackupAt, this.undoDate});

  /// When the user last saved a backup file of the current data.
  final DateTime? lastBackupAt;

  /// When a backup last replaced the data, if that can still be undone.
  final DateTime? undoDate;
}

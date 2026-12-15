import 'dart:io';

import 'package:injectable/injectable.dart';
import 'package:path_provider/path_provider.dart';

/// Folders of the app that no other app can read.
abstract interface class BackupFolders {
  /// For files that are deleted right after use.
  Future<Directory> get temporary;

  /// For files that must stay.
  Future<Directory> get permanent;
}

@LazySingleton(as: BackupFolders)
class DefaultBackupFolders implements BackupFolders {
  const DefaultBackupFolders();

  @override
  Future<Directory> get temporary => getTemporaryDirectory();

  @override
  Future<Directory> get permanent => getApplicationSupportDirectory();
}

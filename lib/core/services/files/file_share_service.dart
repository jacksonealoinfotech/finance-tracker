import 'dart:io';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Hands files to other apps, or lets the user save them.
abstract interface class FileShareService {
  /// Opens the share sheet of the phone for a new file.
  ///
  /// [origin] is where the sheet points to; iPads and Macs need it.
  Future<void> share({
    required String name,
    required String mimeType,
    required Uint8List bytes,
    Rect? origin,
  });
}

@LazySingleton(as: FileShareService)
class DefaultFileShareService implements FileShareService {
  const DefaultFileShareService();

  @override
  Future<void> share({
    required String name,
    required String mimeType,
    required Uint8List bytes,
    Rect? origin,
  }) async {
    final temporary = await getTemporaryDirectory();
    final folder = Directory(path.join(temporary.path, 'exports'));
    // The other app may still be reading the last file after the sheet closes,
    // so old files are removed here instead of right after sharing.
    if (folder.existsSync()) await folder.delete(recursive: true);
    await folder.create(recursive: true);

    final file = File(path.join(folder.path, name));
    await file.writeAsBytes(bytes, flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: mimeType)],
        sharePositionOrigin: origin,
      ),
    );
  }
}

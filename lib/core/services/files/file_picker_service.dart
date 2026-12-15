import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:injectable/injectable.dart';

/// Lets the user choose where a file is saved, or which file to open.
abstract interface class FilePickerService {
  /// Whether the file was saved; `false` when the user cancelled.
  Future<bool> save({required String name, required Uint8List bytes});

  /// The content of the chosen file; `null` when the user cancelled. Throws a
  /// [ValidationException] when it has more than [maxBytes].
  Future<Uint8List?> open({required int maxBytes});
}

@LazySingleton(as: FilePickerService)
class DefaultFilePickerService implements FilePickerService {
  const DefaultFilePickerService();

  @override
  Future<bool> save({required String name, required Uint8List bytes}) async =>
      await FilePicker.saveFile(fileName: name, bytes: bytes) != null;

  @override
  Future<Uint8List?> open({required int maxBytes}) async {
    // Any type: phones do not know the type of database files, and would not
    // let the user choose them.
    final file = await FilePicker.pickFile();
    if (file == null) return null;

    try {
      // In parts, so that a huge file, such as a video, cannot fill the memory.
      final bytes = BytesBuilder(copy: false);
      await for (final part in file.readAsByteStream()) {
        bytes.add(part);
        if (bytes.length > maxBytes) {
          throw const ValidationException(message: 'This file is too large.');
        }
      }
      return bytes.takeBytes();
    } finally {
      // Phones give the app a copy, which would stay in its cache.
      await FilePicker.clearTemporaryFiles();
    }
  }
}

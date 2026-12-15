// Draws the source images for the launcher icons from the in-app logo.
//
//   flutter test tool/generate_app_icons.dart
//   dart run flutter_launcher_icons
import 'dart:io';
import 'dart:ui' as ui;

import 'package:finanace_tracker/core/widgets/brand/app_logo.dart';
import 'package:flutter_test/flutter_test.dart';

const _size = 1024.0;

void main() {
  test('generates the launcher icon sources', () async {
    // iOS, Android and the web crop the corners themselves.
    await _write('icon', const AppLogoPainter(tileRadius: 0));
    await _write(
      'adaptive_background',
      const AppLogoPainter(tileRadius: 0, showMark: false),
    );
    // Android shows about the middle two thirds of an adaptive icon.
    await _write(
      'adaptive_foreground',
      const AppLogoPainter(tileRadius: null, markScale: 0.8),
    );
    // Desktop icons are shown as they are, and macOS expects a margin.
    await _write('icon_desktop', const AppLogoPainter(), margin: 100);
  });
}

Future<void> _write(
  String name,
  AppLogoPainter painter, {
  double margin = 0,
}) async {
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)..translate(margin, margin);
  painter.paint(canvas, ui.Size.square(_size - margin * 2));
  final image = await recorder.endRecording().toImage(
    _size.toInt(),
    _size.toInt(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  await File('assets/icon/$name.png').writeAsBytes(bytes!.buffer.asUint8List());
}

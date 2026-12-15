import 'package:finanace_tracker/core/theme/theme_extensions.dart';
import 'package:flutter/material.dart';

/// The brand mark: an "F" made of chart bars, with a coin at the end.
///
/// The launcher icons are drawn by [AppLogoPainter] too. After changing it,
/// follow the steps in `tool/generate_app_icons.dart`.
class AppLogo extends StatelessWidget {
  /// The mark on its gradient tile, for use on plain surfaces.
  const AppLogo({required this.size, super.key}) : _hasTile = true;

  /// Only the mark, for use on the brand gradient.
  const AppLogo.mark({required this.size, super.key}) : _hasTile = false;

  final double size;
  final bool _hasTile;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: CustomPaint(
      size: Size.square(size),
      painter: _hasTile
          ? const AppLogoPainter()
          : const AppLogoPainter(
              tileRadius: null,
              markScale: 1 / AppLogoPainter.markExtent,
            ),
    ),
  );
}

class AppLogoPainter extends CustomPainter {
  const AppLogoPainter({
    this.tileRadius = 0.23,
    this.showMark = true,
    this.markScale = 1,
  });

  /// Height of the mark as a fraction of the tile.
  static const double markExtent = 0.52;

  static const Color _bars = Colors.white;
  static const Color _coin = Color(0xFFFFB27A);

  /// Corner radius as a fraction of the size, or null for no tile.
  final double? tileRadius;
  final bool showMark;

  /// Size of the mark relative to its usual size on the tile.
  final double markScale;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    if (tileRadius case final radius?) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(area, Radius.circular(size.width * radius)),
        Paint()..shader = AppGradients.light.primaryGradient.createShader(area),
      );
    }
    if (!showMark) return;

    // Drawn on a grid of 100 units, with the mark in the middle.
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..scale(size.width / 100 * markScale)
      ..translate(-50, -50);

    const round = Radius.circular(7.5);
    Path bar(double left, double top, double right, double bottom) =>
        Path()..addRRect(RRect.fromLTRBR(left, top, right, bottom, round));

    final letter = [bar(27.5, 24, 72.5, 39), bar(27.5, 46, 53.5, 61)].fold(
      bar(27.5, 24, 42.5, 76),
      (path, next) => Path.combine(PathOperation.union, path, next),
    );
    canvas
      ..drawPath(letter, Paint()..color = _bars)
      ..drawCircle(const Offset(65, 53.5), 7.5, Paint()..color = _coin)
      ..restore();
  }

  @override
  bool shouldRepaint(AppLogoPainter oldDelegate) =>
      tileRadius != oldDelegate.tileRadius ||
      showMark != oldDelegate.showMark ||
      markScale != oldDelegate.markScale;
}

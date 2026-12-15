import 'package:flutter/material.dart';

/// Colours of the frosted-glass look: the soft backdrop of every page and the
/// translucent surfaces on top of it.
@immutable
class AppGlass extends ThemeExtension<AppGlass> {
  const AppGlass({
    required this.backdropTop,
    required this.backdropBottom,
    required this.glows,
    required this.fillTop,
    required this.fillBottom,
    required this.edgeTop,
    required this.edgeBottom,
    required this.panel,
    required this.sheet,
    required this.shadow,
  });

  final Color backdropTop;
  final Color backdropBottom;

  /// Soft lights of the backdrop: top right, left and bottom right.
  final List<Color> glows;

  /// Fill of cards, from the top left to the bottom right.
  final Color fillTop;
  final Color fillBottom;

  /// Lit edge of cards, from the top left to the bottom right.
  final Color edgeTop;
  final Color edgeBottom;

  /// Fill over blurred content, such as the navigation bar.
  final Color panel;

  /// Like [panel], for longer texts: less of the content shines through.
  final Color sheet;
  final Color shadow;

  static const light = AppGlass(
    backdropTop: Color(0xFFE8F4F3),
    backdropBottom: Color(0xFFF3F6FB),
    glows: [Color(0x668FDCD2), Color(0x66B3CBF8), Color(0x59FFD6BA)],
    fillTop: Color(0xD1FFFFFF),
    fillBottom: Color(0x8CFFFFFF),
    edgeTop: Color(0xFFFFFFFF),
    edgeBottom: Color(0x59FFFFFF),
    panel: Color(0xBFFFFFFF),
    sheet: Color(0xEBF6FAFA),
    shadow: Color(0x1F0B3B44),
  );

  static const dark = AppGlass(
    backdropTop: Color(0xFF091517),
    backdropBottom: Color(0xFF0B151B),
    glows: [Color(0x66116A64), Color(0x5C2A4C8F), Color(0x2E8A4A24)],
    fillTop: Color(0x1FFFFFFF),
    fillBottom: Color(0x0DFFFFFF),
    edgeTop: Color(0x3DFFFFFF),
    edgeBottom: Color(0x0FFFFFFF),
    panel: Color(0xB8152528),
    sheet: Color(0xEB142224),
    shadow: Color(0x52000000),
  );

  @override
  AppGlass copyWith({
    Color? backdropTop,
    Color? backdropBottom,
    List<Color>? glows,
    Color? fillTop,
    Color? fillBottom,
    Color? edgeTop,
    Color? edgeBottom,
    Color? panel,
    Color? sheet,
    Color? shadow,
  }) => AppGlass(
    backdropTop: backdropTop ?? this.backdropTop,
    backdropBottom: backdropBottom ?? this.backdropBottom,
    glows: glows ?? this.glows,
    fillTop: fillTop ?? this.fillTop,
    fillBottom: fillBottom ?? this.fillBottom,
    edgeTop: edgeTop ?? this.edgeTop,
    edgeBottom: edgeBottom ?? this.edgeBottom,
    panel: panel ?? this.panel,
    sheet: sheet ?? this.sheet,
    shadow: shadow ?? this.shadow,
  );

  @override
  AppGlass lerp(covariant AppGlass? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppGlass(
      backdropTop: mix(backdropTop, other.backdropTop),
      backdropBottom: mix(backdropBottom, other.backdropBottom),
      glows: [
        for (final (index, glow) in glows.indexed)
          mix(glow, other.glows[index]),
      ],
      fillTop: mix(fillTop, other.fillTop),
      fillBottom: mix(fillBottom, other.fillBottom),
      edgeTop: mix(edgeTop, other.edgeTop),
      edgeBottom: mix(edgeBottom, other.edgeBottom),
      panel: mix(panel, other.panel),
      sheet: mix(sheet, other.sheet),
      shadow: mix(shadow, other.shadow),
    );
  }
}

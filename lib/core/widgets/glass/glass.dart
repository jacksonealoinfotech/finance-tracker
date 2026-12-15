import 'dart:ui';

import 'package:finanace_tracker/core/responsive/app_radius.dart';
import 'package:finanace_tracker/core/theme/app_glass.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:flutter/material.dart';

/// The soft, coloured page background that glass surfaces are placed on.
/// Opaque, so that a page covers the one below it during a transition.
class GlassBackground extends StatelessWidget {
  const GlassBackground({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Painted once, however often the content on top changes.
        RepaintBoundary(
          child: CustomPaint(painter: _BackdropPainter(context.glass)),
        ),
        child,
      ],
    );
  }
}

/// A [Scaffold] on a [GlassBackground].
class GlassScaffold extends StatelessWidget {
  const GlassScaffold({
    required this.body,
    super.key,
    this.appBar,
    this.floatingActionButton,
    this.bottomNavigationBar,
    this.drawer,
    this.extendBody = false,
  });

  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;
  final Widget? bottomNavigationBar;
  final Widget? drawer;
  final bool extendBody;

  @override
  Widget build(BuildContext context) {
    return GlassBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        extendBody: extendBody,
        appBar: appBar,
        body: body,
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: bottomNavigationBar,
        drawer: drawer,
      ),
    );
  }
}

/// Translucent card with a lit edge.
///
/// Does not blur: the backdrop is soft already, and a blur for each card makes
/// long lists scroll badly. Use [GlassPanel] above content that moves.
class GlassCard extends StatelessWidget {
  const GlassCard({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: CustomPaint(
        painter: _GlassPainter(context.glass),
        child: Material(
          type: MaterialType.transparency,
          borderRadius: AppRadius.borderXl,
          clipBehavior: Clip.antiAlias,
          child: child,
        ),
      ),
    );
  }
}

/// Frosted glass that blurs whatever is behind it.
class GlassPanel extends StatelessWidget {
  const GlassPanel({
    required this.child,
    super.key,
    this.borderRadius = AppRadius.borderXl,
    this.color,
  });

  final Widget child;
  final BorderRadius borderRadius;

  /// The panel colour of the theme when `null`.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final glass = context.glass;

    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: glass.shadow,
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: color ?? glass.panel,
              borderRadius: borderRadius,
              border: Border.all(color: glass.edgeTop),
            ),
            child: Material(type: MaterialType.transparency, child: child),
          ),
        ),
      ),
    );
  }
}

/// The brand gradient with soft circles of light, for headline content.
/// Text on it uses the `onGradient` colour of the theme.
class GradientPanel extends StatelessWidget {
  const GradientPanel({
    required this.child,
    super.key,
    this.borderRadius = BorderRadius.zero,
  });

  final Widget child;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: context.gradients.primaryGradient,
        borderRadius: borderRadius,
        boxShadow: borderRadius == BorderRadius.zero
            ? null
            : context.shadows.large,
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: CustomPaint(
          painter: _CirclesPainter(context.gradients.onGradient),
          child: child,
        ),
      ),
    );
  }
}

class _BackdropPainter extends CustomPainter {
  const _BackdropPainter(this.glass);

  final AppGlass glass;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    canvas.drawRect(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [glass.backdropTop, glass.backdropBottom],
        ).createShader(area),
    );

    void glow(Alignment position, double radius, Color color) {
      final circle = Rect.fromCircle(
        center: position.alongSize(size),
        radius: radius * size.longestSide,
      );
      canvas.drawRect(
        area,
        Paint()
          ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
              .createShader(circle),
      );
    }

    glow(const Alignment(1.1, -0.95), 0.42, glass.glows[0]);
    glow(const Alignment(-1.2, -0.05), 0.40, glass.glows[1]);
    glow(const Alignment(1.1, 0.85), 0.38, glass.glows[2]);
  }

  @override
  bool shouldRepaint(_BackdropPainter oldDelegate) =>
      oldDelegate.glass != glass;
}

class _GlassPainter extends CustomPainter {
  const _GlassPainter(this.glass);

  final AppGlass glass;

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    final shape = AppRadius.borderXl.toRRect(area);

    // Only around the card: inside, it would shine through the glass.
    canvas
      ..save()
      ..clipPath(
        Path()
          ..fillType = PathFillType.evenOdd
          ..addRect(area.inflate(40))
          ..addRRect(shape),
      )
      ..drawRRect(
        shape.shift(const Offset(0, 6)),
        Paint()
          ..color = glass.shadow
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      )
      ..restore();

    Shader diagonal(Color from, Color to) => LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [from, to],
    ).createShader(area);

    canvas
      ..drawRRect(
        shape,
        Paint()..shader = diagonal(glass.fillTop, glass.fillBottom),
      )
      ..drawRRect(
        shape.deflate(0.5),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..shader = diagonal(glass.edgeTop, glass.edgeBottom),
      );
  }

  @override
  bool shouldRepaint(_GlassPainter oldDelegate) => oldDelegate.glass != glass;
}

class _CirclesPainter extends CustomPainter {
  const _CirclesPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.shortestSide;
    final paint = Paint()..color = color.withValues(alpha: 0.06);
    canvas
      ..drawCircle(Offset(size.width, 0), unit * 0.62, paint)
      ..drawCircle(Offset(size.width * 0.82, size.height), unit * 0.42, paint);
  }

  @override
  bool shouldRepaint(_CirclesPainter oldDelegate) => oldDelegate.color != color;
}

import 'package:finanace_tracker/core/constants/app_durations.dart';
import 'package:finanace_tracker/core/responsive/app_radius.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:flutter/material.dart';

/// Rebuilds while [value] grows from zero, and moves on when it changes.
class AnimatedValue extends StatelessWidget {
  const AnimatedValue({required this.value, required this.builder, super.key});

  final double value;
  final Widget Function(BuildContext context, double value) builder;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppDurations.grow,
      curve: Curves.easeOutCubic,
      builder: (context, value, _) => builder(context, value),
    );
  }
}

/// Horizontal bar that fills up to [value], from 0 to 1.
class AnimatedBar extends StatelessWidget {
  const AnimatedBar({
    required this.value,
    super.key,
    this.color,
    this.height = 8,
  });

  final double value;

  /// The primary colour when `null`.
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    return AnimatedValue(
      value: value.clamp(0, 1),
      builder: (context, value) => LinearProgressIndicator(
        value: value,
        minHeight: height,
        borderRadius: AppRadius.borderFull,
        color: color,
        backgroundColor: context.colors.onSurface.withValues(alpha: 0.1),
      ),
    );
  }
}

/// One line of text that rolls over to the new text when it changes.
class AnimatedText extends StatelessWidget {
  const AnimatedText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppDurations.normal,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(
        alignment: AlignmentDirectional.centerStart,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: animation.drive(
            Tween(begin: const Offset(0, 0.35), end: Offset.zero),
          ),
          child: child,
        ),
      ),
      child: Text(text, key: ValueKey(text), style: style),
    );
  }
}

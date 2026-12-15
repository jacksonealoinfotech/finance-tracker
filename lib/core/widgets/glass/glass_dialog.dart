import 'dart:ui';

import 'package:finanace_tracker/core/constants/app_durations.dart';
import 'package:flutter/material.dart';

/// Like [showDialog], but blurs the page behind and lets the dialog grow in.
Future<T?> showGlassDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);

  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black38,
    transitionDuration: reduceMotion ? Duration.zero : AppDurations.normal,
    pageBuilder: (context, _, _) => SafeArea(child: Builder(builder: builder)),
    transitionBuilder: (context, animation, _, child) {
      final eased = animation.drive(CurveTween(curve: Curves.easeOutCubic));
      return Stack(
        fit: StackFit.expand,
        children: [
          // Taps go through to the barrier, which closes the dialog.
          IgnorePointer(
            child: AnimatedBuilder(
              animation: eased,
              builder: (_, _) => BackdropFilter(
                filter: ImageFilter.blur(
                  sigmaX: 8 * eased.value,
                  sigmaY: 8 * eased.value,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
          FadeTransition(
            opacity: eased,
            child: ScaleTransition(
              scale: eased.drive(Tween(begin: 0.92, end: 1)),
              child: child,
            ),
          ),
        ],
      );
    },
  );
}

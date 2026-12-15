import 'package:finanace_tracker/core/widgets/animations/press_scale.dart';
import 'package:flutter/widgets.dart';

/// Tappable area that gives way a little while it is pressed.
class TapScaleFeedback extends StatelessWidget {
  const TapScaleFeedback({
    required this.child,
    super.key,
    this.onTap,
    this.scaleDownFactor = 0.96,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double scaleDownFactor;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      isEnabled: onTap != null,
      scale: scaleDownFactor,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: child,
      ),
    );
  }
}

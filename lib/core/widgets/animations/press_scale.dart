import 'package:finanace_tracker/core/constants/app_durations.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Makes [child] give way a little while it is pressed. Only the look: taps
/// are still handled by [child].
class PressScale extends StatefulWidget {
  const PressScale({
    required this.child,
    super.key,
    this.isEnabled = true,
    this.scale = 0.97,
  });

  final Widget child;
  final bool isEnabled;

  /// The size while pressed.
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  Offset? _start;

  void _set(Offset? start) {
    if ((start == null) == (_start == null)) return;
    setState(() => _start = start);
  }

  @override
  Widget build(BuildContext context) {
    final isPressed =
        _start != null &&
        widget.isEnabled &&
        !MediaQuery.disableAnimationsOf(context);

    return Listener(
      onPointerDown: (event) => _set(event.position),
      onPointerUp: (_) => _set(null),
      onPointerCancel: (_) => _set(null),
      // The finger scrolls instead of tapping.
      onPointerMove: (event) {
        final start = _start;
        if (start != null && (event.position - start).distance > kTouchSlop) {
          _set(null);
        }
      },
      child: AnimatedScale(
        scale: isPressed ? widget.scale : 1,
        duration: AppDurations.fast,
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

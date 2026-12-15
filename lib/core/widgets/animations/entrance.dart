import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Lets the parts of a page rise into place one after another, once.
///
/// [builder] receives a function that wraps the part at an index. Parts that
/// are built later, e.g. by scrolling, appear without an animation.
class EntranceGroup extends StatefulWidget {
  const EntranceGroup({required this.builder, super.key});

  final Widget Function(
    BuildContext context,
    Widget Function(int index, Widget child) enter,
  )
  builder;

  @override
  State<EntranceGroup> createState() => _EntranceGroupState();
}

class _EntranceGroupState extends State<EntranceGroup>
    with SingleTickerProviderStateMixin {
  /// Parts after this one enter together with it.
  static const _lastStep = 6;
  static const double _stepShare = 0.09;
  static const double _partShare = 1 - _lastStep * _stepShare;

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 750),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else if (_controller.isDismissed) {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _enter(int index, Widget child) {
    final start = math.min(index, _lastStep) * _stepShare;
    final animation = _controller.drive(
      CurveTween(
        curve: Interval(
          start,
          math.min(start + _partShare, 1),
          curve: Curves.easeOutCubic,
        ),
      ),
    );
    return FadeTransition(
      opacity: animation,
      child: AnimatedBuilder(
        animation: animation,
        builder: (_, child) => Transform.translate(
          offset: Offset(0, 28 * (1 - animation.value)),
          child: child,
        ),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _enter);
}

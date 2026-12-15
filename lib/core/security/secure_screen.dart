import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Keeps [child] out of the list of recent apps: blurs it when the app goes to
/// the background, and tells Android to show no preview.
class SecureScreen extends StatefulWidget {
  const SecureScreen({
    required this.child,
    super.key,
    this.enableBlurOnBackground = true,
    this.blurSigma = 20.0,
  });

  final Widget child;
  final bool enableBlurOnBackground;
  final double blurSigma;

  @override
  State<SecureScreen> createState() => _SecureScreenState();
}

class _SecureScreenState extends State<SecureScreen>
    with WidgetsBindingObserver {
  static const _channel = MethodChannel('finance_tracker/screen_privacy');

  bool _isBackgrounded = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _updateAndroidPreview();
  }

  @override
  void didUpdateWidget(SecureScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enableBlurOnBackground != widget.enableBlurOnBackground) {
      _updateAndroidPreview();
    }
  }

  /// Android takes its preview without waiting for the blur. See MainActivity.
  Future<void> _updateAndroidPreview() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod<void>(
        'hidePreview',
        widget.enableBlurOnBackground,
      );
    } on MissingPluginException {
      // In tests there is no Android activity.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final shouldBlur =
        widget.enableBlurOnBackground &&
        (state == AppLifecycleState.inactive ||
            state == AppLifecycleState.paused ||
            state == AppLifecycleState.hidden);

    if (shouldBlur != _isBackgrounded) {
      setState(() {
        _isBackgrounded = shouldBlur;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.passthrough,
      children: [
        widget.child,
        if (_isBackgrounded)
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(
                sigmaX: widget.blurSigma,
                sigmaY: widget.blurSigma,
              ),
              child: ColoredBox(
                color: Theme.of(context).colorScheme.surface
                    .withValues(alpha: 0.8),
                child: const Center(
                  child: Icon(Icons.lock_outline_rounded, size: 48),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

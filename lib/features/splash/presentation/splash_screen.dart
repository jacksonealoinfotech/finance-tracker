import 'dart:async';

import 'package:finanace_tracker/core/widgets/glass/glass.dart';
import 'package:finanace_tracker/core/constants/app_durations.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/widgets/animations/app_animate.dart';
import 'package:flutter/material.dart';

/// Shows the brand briefly, then opens home. The router sends users without a
/// profile to setup instead.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  static const Duration displayTime = Duration(milliseconds: 1500);

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(
      SplashScreen.displayTime,
      () => const HomeRoute().go(context),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final foreground = context.gradients.onGradient;

    return Scaffold(
      body: GradientPanel(
        child: Center(
          child: AppAnimate(
            type: AnimationType.scale,
            duration: AppDurations.slow,
            curve: Curves.easeOutBack,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.account_balance_wallet_rounded,
                  size: 88,
                  color: foreground,
                ),
                Gap.v16,
                Text(
                  'Finance Tracker',
                  style: context.text.headlineMedium?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Gap.v8,
                Text(
                  'Know where your money goes',
                  style: context.text.bodyLarge?.copyWith(color: foreground),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

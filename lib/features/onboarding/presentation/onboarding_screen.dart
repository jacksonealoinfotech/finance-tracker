import 'package:finanace_tracker/core/widgets/glass/glass.dart';
import 'package:finanace_tracker/core/widgets/animations/app_animate.dart';
import 'package:finanace_tracker/core/constants/app_durations.dart';
import 'package:finanace_tracker/core/responsive/app_insets.dart';
import 'package:finanace_tracker/core/responsive/app_radius.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/widgets/buttons/app_button.dart';
import 'package:flutter/material.dart';

/// Short introduction shown before setup.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _pages = <({IconData icon, String title, String message})>[
    (
      icon: Icons.receipt_long_rounded,
      title: 'Track your money',
      message: 'Record income, expenses and transfers in a few taps.',
    ),
    (
      icon: Icons.event_available_rounded,
      title: 'Never miss a payment',
      message: 'See EMIs, bills and salary dates in one calendar.',
    ),
    (
      icon: Icons.insights_rounded,
      title: 'Understand your money',
      message: 'Set budgets, save for goals and see where money goes.',
    ),
  ];

  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() => const GetStartedRoute().push<void>(context);

  void _next() {
    if (_index == _pages.length - 1) {
      _finish();
    } else {
      _controller.nextPage(
        duration: AppDurations.normal,
        curve: Curves.easeInOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassScaffold(
      body: SafeArea(
        child: Padding(
          padding: AppInsets.allMd,
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _finish,
                  child: const Text('Skip'),
                ),
              ),
              Expanded(
                child: PageView(
                  controller: _controller,
                  onPageChanged: (index) => setState(() => _index = index),
                  children: [
                    for (final page in _pages)
                      _OnboardingPage(
                        icon: page.icon,
                        title: page.title,
                        message: page.message,
                      ),
                  ],
                ),
              ),
              Semantics(
                label: 'Page ${_index + 1} of ${_pages.length}',
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _pages.length; i++)
                      AnimatedContainer(
                        duration: AppDurations.fast,
                        margin: AppInsets.allXs / 2,
                        width: i == _index ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: AppRadius.borderFull,
                          color: i == _index
                              ? context.colors.primary
                              : context.colors.outlineVariant,
                        ),
                      ),
                  ],
                ),
              ),
              Gap.v24,
              AppButton(
                text: _index == _pages.length - 1 ? 'Get started' : 'Next',
                isFullWidth: true,
                onPressed: _next,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OnboardingPage extends StatelessWidget {
  const _OnboardingPage({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        child: Column(
          children: [
            AppAnimate(
              type: AnimationType.scale,
              duration: AppDurations.slow,
              curve: Curves.easeOutBack,
              child: SizedBox.square(
                dimension: 160,
                child: GlassCard(
                  child: Icon(icon, size: 80, color: context.colors.primary),
                ),
              ),
            ),
            Gap.v32,
            Text(
              title,
              textAlign: TextAlign.center,
              style: context.text.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            Gap.v12,
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.text.bodyLarge?.copyWith(
                color: context.colors.outline,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

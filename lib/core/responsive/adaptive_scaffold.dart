import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/widgets/glass/glass.dart';
import 'package:finanace_tracker/core/constants/app_durations.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/responsive/responsive_context.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Navigation item model for adaptive shell scaffolds.
final class AdaptiveNavigationDestination {
  const AdaptiveNavigationDestination({
    required this.icon,
    required this.label,
    this.selectedIcon,
    this.badgeText,
  });

  final Widget icon;
  final Widget? selectedIcon;
  final String label;
  final String? badgeText;
}

/// Adaptive navigation scaffold switching between:
/// - Bottom [NavigationBar] on compact (phone) screens.
/// - Side [NavigationRail] on medium (tablet) screens.
/// - Persistent side [NavigationDrawer] on expanded (desktop) screens.
class AdaptiveNavigationScaffold extends StatelessWidget {
  const AdaptiveNavigationScaffold({
    required this.destinations,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.body,
    super.key,
    this.appBar,
    this.floatingActionButton,
  });

  final List<AdaptiveNavigationDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final Widget body;
  final PreferredSizeWidget? appBar;
  final Widget? floatingActionButton;

  @override
  Widget build(BuildContext context) {
    final content = _TabTransition(index: selectedIndex, child: body);
    void select(int index) {
      HapticFeedback.selectionClick().ignore();
      onDestinationSelected(index);
    }

    if (context.isCompact) {
      return GlassScaffold(
        appBar: appBar,
        // Pages scroll behind the floating navigation bar.
        extendBody: true,
        body: Builder(
          builder: (context) {
            final media = MediaQuery.of(context);
            return MediaQuery(
              // Also keeps the floating buttons of the pages above the bar.
              data: media.copyWith(
                viewPadding: media.viewPadding.copyWith(
                  bottom: media.padding.bottom,
                ),
              ),
              child: content,
            );
          },
        ),
        floatingActionButton: floatingActionButton,
        bottomNavigationBar: DecoratedBox(
          // Content fades out instead of showing up again below the bar.
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              stops: const [0, 0.7],
              colors: [
                context.glass.backdropBottom.withValues(alpha: 0),
                context.glass.backdropBottom,
              ],
            ),
          ),
          child: SafeArea(
            top: false,
            minimum: const EdgeInsets.fromLTRB(
              AppSpacing.xs,
              0,
              AppSpacing.xs,
              AppSpacing.xs,
            ),
            child: GlassPanel(
              child: Padding(
                // Keeps the outer indicators off the rounded edge.
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xxs),
                child: NavigationBar(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: select,
                  destinations: destinations.map((dest) {
                    return NavigationDestination(
                      icon: dest.icon,
                      selectedIcon: dest.selectedIcon,
                      label: dest.label,
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      );
    }

    if (context.isMedium) {
      return GlassScaffold(
        appBar: appBar,
        floatingActionButton: floatingActionButton,
        body: Row(
          children: [
            NavigationRail(
              selectedIndex: selectedIndex,
              onDestinationSelected: select,
              labelType: NavigationRailLabelType.selected,
              destinations: destinations.map((dest) {
                return NavigationRailDestination(
                  icon: dest.icon,
                  selectedIcon: dest.selectedIcon ?? dest.icon,
                  label: Text(dest.label),
                );
              }).toList(),
            ),
            const VerticalDivider(thickness: 1, width: 1),
            Expanded(child: content),
          ],
        ),
      );
    }

    // Expanded / Desktop mode
    return GlassScaffold(
      appBar: appBar,
      floatingActionButton: floatingActionButton,
      body: Row(
        children: [
          SizedBox(
            width: 280,
            child: NavigationDrawer(
              selectedIndex: selectedIndex,
              onDestinationSelected: select,
              children: [
                const SizedBox(height: 16),
                ...destinations.map((dest) {
                  return NavigationDrawerDestination(
                    icon: dest.icon,
                    selectedIcon: dest.selectedIcon,
                    label: Text(dest.label),
                  );
                }),
              ],
            ),
          ),
          const VerticalDivider(thickness: 1, width: 1),
          Expanded(child: content),
        ],
      ),
    );
  }
}

/// Fades and lifts the page in when another tab is chosen.
class _TabTransition extends StatefulWidget {
  const _TabTransition({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  State<_TabTransition> createState() => _TabTransitionState();
}

class _TabTransitionState extends State<_TabTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppDurations.normal,
    value: 1,
  );
  late final Animation<double> _animation = _controller.drive(
    CurveTween(curve: Curves.easeOutCubic),
  );

  @override
  void didUpdateWidget(_TabTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index &&
        !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _animation,
    child: SlideTransition(
      position: _animation.drive(
        Tween(begin: const Offset(0, 0.02), end: Offset.zero),
      ),
      child: widget.child,
    ),
  );
}

import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/widgets/glass/glass.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_launcher.dart';

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

  testWidgets('the end of a tab can be scrolled above the navigation bar', (
    tester,
  ) async {
    await launch(tester, savedProfile: savedProfile);
    await tapText(tester, 'Settings');
    // The list only knows its full length once the end is built.
    for (var i = 0; i < 3; i++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
      await tester.pumpAndSettle();
    }

    expect(
      tester.getBottomLeft(find.text('About')).dy,
      lessThan(tester.getTopLeft(find.byType(NavigationBar)).dy),
    );
  });

  testWidgets('with reduced motion, another tab is there at once', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await launch(tester, savedProfile: savedProfile);
    await tester.tap(find.text('Settings'));
    await tester.pump();

    final fades = tester.widgetList<FadeTransition>(
      find.ancestor(
        of: find.text('Accounts'),
        matching: find.byType(FadeTransition),
      ),
    );
    expect(fades, isNotEmpty);
    expect(fades.map((fade) => fade.opacity.value), everyElement(1));
  });

  for (final (width, navigation) in [
    (800.0, NavigationRail),
    (1300.0, NavigationDrawer),
  ]) {
    testWidgets('uses a $navigation on a $width wide screen', (tester) async {
      await launch(tester, savedProfile: savedProfile);
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpAndSettle();

      expect(find.byType(navigation), findsOneWidget);
      expect(find.byType(GlassBackground), findsOneWidget);
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Employee • INR'), findsOneWidget);
    });
  }
}

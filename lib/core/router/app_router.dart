import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/router/router_observer.dart';
import 'package:finanace_tracker/core/router/router_refresh_stream.dart';
import 'package:finanace_tracker/core/security/redacting_logger.dart';
import 'package:finanace_tracker/core/security/token_manager.dart';
import 'package:finanace_tracker/core/services/analytics/analytics_service.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/core/widgets/views/not_found_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Factory creating configured [GoRouter] with typed routes and a profile setup guard.
GoRouter createAppRouter({
  required TokenManager tokenManager,
  required RedactingLogger logger,
  required AnalyticsService analytics,
  required bool Function() hasProfile,
}) {
  return GoRouter(
    navigatorKey: MessengerService.rootNavigatorKey,
    initialLocation: const SplashRoute().location,
    routes: $appRoutes,
    refreshListenable: GoRouterRefreshStream(
      tokenManager.isAuthenticatedStream,
    ),
    observers: [AppRouterObserver(logger: logger, analytics: analytics)],
    errorBuilder: (context, state) =>
        NotFoundScreen(errorMessage: state.error?.message),
    redirect: (BuildContext context, GoRouterState state) {
      final location = state.matchedLocation;
      if (location == const SplashRoute().location) return null;

      // The app needs a profile (name, currency) before anything else.
      final setup = const SetupRoute().location;
      final introduction = const OnboardingRoute().location;
      if (!hasProfile()) {
        final isFirstLaunchScreen = [
          introduction,
          const GetStartedRoute().location,
          setup,
          // To move to a new phone without entering a profile first.
          const BackupRoute().location,
        ].contains(location);
        return isFirstLaunchScreen ? null : introduction;
      }
      return location == setup ? const HomeRoute().location : null;
    },
  );
}

import 'dart:async';

import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/notifications/notification_service.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/localization/generated/app_localizations.dart';
import 'package:finanace_tracker/core/localization/locale_cubit.dart';
import 'package:finanace_tracker/core/router/app_router.dart';
import 'package:finanace_tracker/core/security/redacting_logger.dart';
import 'package:finanace_tracker/core/security/secure_screen.dart';
import 'package:finanace_tracker/core/security/session_cubit.dart';
import 'package:finanace_tracker/core/security/token_manager.dart';
import 'package:finanace_tracker/core/services/analytics/analytics_service.dart';
import 'package:finanace_tracker/core/theme/app_theme.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/profile/presentation/profile_cubit.dart';
import 'package:finanace_tracker/features/security/presentation/app_lock_gate.dart';
import 'package:finanace_tracker/features/security/presentation/bloc/app_lock_cubit.dart';
import 'package:finanace_tracker/features/settings/presentation/bloc/preferences_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Root application widget configuring global providers, router, theme, and localization.
class App extends StatefulWidget {
  const App({super.key});

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final GoRouter _router;
  late final StreamSubscription<String> _openedNotifications;

  @override
  void initState() {
    super.initState();
    _router = createAppRouter(
      tokenManager: getIt<TokenManager>(),
      logger: getIt<RedactingLogger>(),
      analytics: getIt<AnalyticsService>(),
      hasProfile: () => getIt<ProfileCubit>().state != null,
    );
    _openedNotifications = getIt<NotificationService>().openedPayloads.listen(
      _openFromNotification,
    );
  }

  /// Opens the page of a tapped notification. When the tap started the app,
  /// this waits for the splash screen, which would replace the page.
  void _openFromNotification(String location) {
    final delegate = _router.routerDelegate;
    bool isStarting() {
      final matches = delegate.currentConfiguration;
      return matches.isEmpty ||
          matches.uri.path == const SplashRoute().location;
    }

    if (!isStarting()) {
      unawaited(_router.push<void>(location));
      return;
    }
    late final VoidCallback onChange;
    onChange = () {
      if (isStarting()) return;
      delegate.removeListener(onChange);
      // Not during the navigation that is being reported.
      scheduleMicrotask(() => _router.push<void>(location).ignore());
    };
    delegate.addListener(onChange);
  }

  @override
  void dispose() {
    unawaited(_openedNotifications.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ProfileCubit>.value(value: getIt<ProfileCubit>()),
        BlocProvider<AppLockCubit>.value(value: getIt<AppLockCubit>()),
        BlocProvider<PreferencesCubit>.value(value: getIt<PreferencesCubit>()),
        BlocProvider<LocaleCubit>(create: (_) => LocaleCubit()),
        BlocProvider<SessionCubit>(
          create: (_) => SessionCubit(tokenManager: getIt<TokenManager>()),
        ),
      ],
      child: Builder(
        builder: (context) {
          final themeMode = context.select(
            (PreferencesCubit cubit) => cubit.state.themeMode,
          );
          final locale = context.watch<LocaleCubit>().state;

          return MaterialApp.router(
            title: 'Finance Tracker',
            debugShowCheckedModeBanner: false,
            scaffoldMessengerKey: MessengerService.scaffoldMessengerKey,
            routerConfig: _router,

            // Theme Configuration
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,

            // Localization Configuration
            locale: locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: AppLocalizations.localizationsDelegates,

            // Global decorators: hidden app preview and app lock
            builder: (context, child) => SecureScreen(
              enableBlurOnBackground: context
                  .watch<AppLockCubit>()
                  .state
                  .settings
                  .hideInAppSwitcher,
              child: AppLockGate(child: child ?? const SizedBox.shrink()),
            ),
          );
        },
      ),
    );
  }
}

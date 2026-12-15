import 'dart:async';

import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/error/app_exception.dart';
import 'package:finanace_tracker/core/error/global_error_handler.dart';
import 'package:finanace_tracker/core/notifications/notification_service.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/security/redacting_logger.dart';
import 'package:finanace_tracker/core/security/token_manager.dart';
import 'package:finanace_tracker/core/utils/app_bloc_observer.dart';
import 'package:finanace_tracker/core/widgets/views/startup_error_app.dart';
import 'package:finanace_tracker/features/budgets/domain/services/budget_alert_service.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/schedules/domain/services/payment_reminder_service.dart';
import 'package:finanace_tracker/features/security/presentation/bloc/app_lock_cubit.dart';
import 'package:finanace_tracker/features/settings/presentation/bloc/preferences_cubit.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:path_provider/path_provider.dart';

/// Bootstraps core services, DI, hydration, system UI, and launches the app inside [runZonedGuarded].
Future<void> bootstrap({
  required Flavor flavor,
  required Widget Function() builder,
}) async {
  await runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      // 1. Initialize environment & active flavor
      AppEnv.initialize(appFlavor: flavor);

      // 2. Initialize HydratedBloc storage
      HydratedBloc.storage = await HydratedStorage.build(
        storageDirectory: kIsWeb
            ? HydratedStorageDirectory.web
            : HydratedStorageDirectory(
                (await getApplicationDocumentsDirectory()).path,
              ),
      );

      // 3. Configure Dependency Injection
      await configureDependencies(flavor.name);

      // 4. Initialize TokenManager (handles iOS keychain purge on fresh install)
      await getIt<TokenManager>().initialize();

      // 5. Initialize Notification Service facade
      try {
        await getIt<NotificationService>().initialize();
      } on Exception catch (error, stackTrace) {
        // The app works without reminders.
        getIt<RedactingLogger>().error(
          'Could not start notifications',
          error,
          stackTrace,
        );
      }

      // 6. Attach Global Error Handlers (Flutter, PlatformDispatcher, Isolates)
      GlobalErrorHandler.initialize(
        talker: getIt<RedactingLogger>().talkerInstance,
      );

      // 7. Attach Global Bloc Observer
      Bloc.observer = AppBlocObserver(logger: getIt<RedactingLogger>());

      // 8. Configure edge-to-edge system UI and device orientations
      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);

      // Material 3 edge-to-edge styling
      await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

      // 9. Open the database, then launch the app
      await _openDatabaseAndRun(builder);
    },
    (error, stackTrace) {
      if (getIt.isRegistered<RedactingLogger>()) {
        getIt<RedactingLogger>().critical(
          'Uncaught Zone Error',
          error,
          stackTrace,
        );
      } else {
        debugPrint('Uncaught Zone Error before DI init: $error\n$stackTrace');
      }
    },
  );
}

/// The app needs its data, so it only starts once the database is open. If that
/// fails, a screen with a retry button is shown instead.
Future<void> _openDatabaseAndRun(Widget Function() builder) async {
  final logger = getIt<RedactingLogger>();
  try {
    await getIt<AppDatabase>().initialize();
  } on DatabaseException catch (error, stackTrace) {
    logger.critical('Could not open the database', error.cause, stackTrace);
    runApp(StartupErrorApp(onRetry: () => _openDatabaseAndRun(builder)));
    return;
  }

  // Before anything is shown, so that a locked app never shows its data.
  final lock = await getIt<AppLockCubit>().start();
  if (lock case FailureResult(:final failure)) {
    logger.critical('Could not read the app lock', failure);
    runApp(StartupErrorApp(onRetry: () => _openDatabaseAndRun(builder)));
    return;
  }

  // Not essential: the normal theme and date format are used instead.
  final preferences = await getIt<PreferencesCubit>().start();
  if (preferences case FailureResult(:final failure)) {
    logger.error('Could not read the preferences', failure);
  }

  // Not essential: the next start tries again.
  final refreshed = await getIt<RecurringScheduleRepository>()
      .refreshOccurrences();
  if (refreshed case FailureResult(:final failure)) {
    logger.error('Could not refresh scheduled payments', failure);
  }

  getIt<PaymentReminderService>().start();
  getIt<BudgetAlertService>().start();
  runApp(builder());
}

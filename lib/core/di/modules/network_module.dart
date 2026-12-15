import 'package:finanace_tracker/features/backup/domain/backup_repository.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/remote_config_hook.dart';
import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/network/dio_client.dart';
import 'package:finanace_tracker/core/network/interceptors/auth_interceptor.dart';
import 'package:finanace_tracker/core/network/interceptors/connectivity_interceptor.dart';
import 'package:finanace_tracker/core/network/interceptors/logging_interceptor.dart';
import 'package:finanace_tracker/core/network/interceptors/retry_interceptor.dart';
import 'package:finanace_tracker/core/notifications/default_notification_service.dart';
import 'package:finanace_tracker/core/notifications/firebase_messaging_service.dart';
import 'package:finanace_tracker/core/notifications/local_notification_service.dart';
import 'package:finanace_tracker/core/notifications/notification_service.dart';
import 'package:finanace_tracker/core/security/device_auth_service.dart';
import 'package:finanace_tracker/core/security/certificate_pinning_adapter.dart';
import 'package:finanace_tracker/core/security/device_integrity_service.dart';
import 'package:finanace_tracker/core/security/redacting_logger.dart';
import 'package:finanace_tracker/core/security/secure_storage_service.dart';
import 'package:finanace_tracker/core/security/secure_token_storage.dart';
import 'package:finanace_tracker/core/security/security_interceptor.dart';
import 'package:finanace_tracker/core/security/security_service.dart';
import 'package:finanace_tracker/core/security/token_manager.dart';
import 'package:finanace_tracker/core/security/token_storage.dart';
import 'package:finanace_tracker/core/services/analytics/analytics_service.dart';
import 'package:finanace_tracker/core/services/crash/crash_reporting_service.dart';
import 'package:finanace_tracker/core/services/permissions/permission_service.dart';
import 'package:injectable/injectable.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talker/talker.dart';

@module
abstract class NetworkModule {
  @lazySingleton
  Connectivity get connectivity => Connectivity();

  @lazySingleton
  Talker get talker => Talker();

  @lazySingleton
  RedactingLogger redactingLogger(Talker talker) => RedactingLogger(talker);

  @lazySingleton
  TokenStorage get tokenStorage => SecureTokenStorage();

  @lazySingleton
  SecureStorageService get secureStorageService =>
      DefaultSecureStorageService();

  @lazySingleton
  TokenManager tokenManager(TokenStorage storage, SharedPreferences prefs) =>
      TokenManager(tokenStorage: storage, preferences: prefs);

  @lazySingleton
  SecurityService securityService(
    TokenManager tokenManager,
    SecureStorageService secureStorageService,
    AppDatabase appDatabase,
    BackupRepository backups,
  ) => SecurityService(
    tokenManager: tokenManager,
    secureStorageService: secureStorageService,
    onDatabaseWipe: () async {
      await appDatabase.wipeAllData();
      await backups.deleteUndoCopy();
    },
  );

  @lazySingleton
  DeviceIntegrityService get deviceIntegrityService =>
      DefaultDeviceIntegrityService();

  @lazySingleton
  DeviceAuthService get deviceAuthService => DefaultDeviceAuthService();

  @lazySingleton
  RemoteConfigHook get remoteConfigHook => DefaultRemoteConfigService();

  @lazySingleton
  PermissionService get permissionService => DefaultPermissionService();

  @lazySingleton
  AnalyticsService get analyticsService => DefaultAnalyticsService();

  @lazySingleton
  CrashReportingService get crashReportingService =>
      DefaultCrashReportingService();

  @lazySingleton
  NotificationService notificationService() {
    return DefaultNotificationService(
      localNotifications: LocalNotificationService(),
      firebaseMessaging: FirebaseMessagingService(),
    );
  }

  @lazySingleton
  DioClient dioClient(
    Connectivity connectivity,
    RedactingLogger logger,
    TokenManager tokenManager,
  ) {
    // 1. Build Certificate Pinning Adapter (enforcing SPKI hashes in staging/prod)
    final pinningAdapter = createCertificatePinningAdapter(
      allowedPins: [AppEnv.primaryCertPin, AppEnv.backupCertPin],
      isEnabled: AppEnv.enableCertificatePinning,
    );

    // 2. Prepare interceptor chain
    final rawDio = Dio();
    final interceptors = <Interceptor>[
      SecurityInterceptor(),
      ConnectivityInterceptor(connectivity: connectivity),
      AuthInterceptor(
        tokenManager: tokenManager,
        dio: rawDio,
        // Only end the session. A rejected token must never delete the
        // user's local finance data.
        onForceLogout: tokenManager.clearTokens,
      ),
      LoggingInterceptor(logger: logger),
      RetryInterceptor(dio: rawDio),
    ];

    return DioClient.create(
      interceptors: interceptors,
      adapter: pinningAdapter,
    );
  }
}

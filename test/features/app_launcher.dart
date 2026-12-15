import 'dart:io';

import 'package:finanace_tracker/app.dart';
import 'package:finanace_tracker/core/constants/storage_keys.dart';
import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/notifications/notification_service.dart';
import 'package:finanace_tracker/features/backup/data/backup_folders.dart';
import 'package:finanace_tracker/features/settings/presentation/bloc/preferences_cubit.dart';
import 'package:finanace_tracker/features/splash/presentation/splash_screen.dart';
import 'package:finanace_tracker/core/security/device_auth_service.dart';
import 'package:finanace_tracker/features/security/data/pin_hasher.dart';
import 'package:finanace_tracker/features/security/presentation/bloc/app_lock_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hydrated_bloc/hydrated_bloc.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'fake_device_auth.dart';
import 'fake_notifications.dart';

class _MockStorage extends Mock implements Storage;

/// The plugin that finds the real folders does not work in widget tests.
class _NoFolders implements BackupFolders {
  @override
  Future<Directory> get temporary async => Directory('does-not-exist');

  @override
  Future<Directory> get permanent => temporary;
}

const savedProfile = '{"name":"Ravi","currency":"inr","occupation":"employee"}';

/// Starts the app on a small phone, to catch layout overflows, and waits for
/// the splash screen to finish. [prepare] can fill the empty test database.
Future<void> launch(
  WidgetTester tester, {
  String? savedProfile,
  Future<void> Function()? prepare,
}) async {
  // Fail when a tap misses its target, instead of only printing a warning.
  WidgetController.hitTestWarningShouldBeFatal = true;
  final storage = _MockStorage();
  when(() => storage.write(any(), any<dynamic>())).thenAnswer((_) async {});
  when(() => storage.read(any())).thenReturn(null);
  HydratedBloc.storage = storage;
  SharedPreferences.setMockInitialValues({
    StorageKeys.userProfile: ?savedProfile,
  });
  FlutterSecureStorage.setMockInitialValues({});
  await configureDependencies();
  sqfliteFfiInit();
  final database = AppDatabase(
    // Without an isolate, so that it works with the fake time of widget tests.
    // A new factory each time, because its locks belong to the test's zone.
    factory: createDatabaseFactoryFfi(noIsolate: true),
    databasePath: inMemoryDatabasePath,
  );
  getIt
    ..unregister<NotificationService>()
    ..registerSingleton<NotificationService>(FakeNotifications())
    ..unregister<DeviceAuthService>()
    ..registerSingleton<DeviceAuthService>(FakeDeviceAuth())
    ..unregister<PinHasher>()
    ..registerSingleton(const PinHasher(iterations: 1, inBackground: false))
    ..unregister<BackupFolders>()
    ..registerSingleton<BackupFolders>(_NoFolders())
    ..unregister<AppDatabase>()
    ..registerSingleton<AppDatabase>(database);
  await database.initialize();
  await prepare?.call();
  await getIt<AppLockCubit>().start();
  await getIt<PreferencesCubit>().start();

  // A small phone, to catch layout overflows.
  tester.view.physicalSize = const Size(360, 640);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const App());
  await tester.pump();
  // The lock screen may cover it.
  expect(find.byType(SplashScreen, skipOffstage: false), findsOneWidget);
  await tester.pump(SplashScreen.displayTime);
  await tester.pumpAndSettle();
}

Future<void> tapText(WidgetTester tester, String text) async {
  // Long lists only build what is on screen, so scroll until it exists.
  for (var i = 0; i < 10 && find.text(text).evaluate().isEmpty; i++) {
    await tester.drag(find.byType(ListView).last, const Offset(0, -200));
    await tester.pumpAndSettle();
  }
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
}

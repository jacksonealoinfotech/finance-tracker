import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/notifications/notification_service.dart';
import 'package:finanace_tracker/core/security/device_auth_service.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/security/domain/app_lock_repository.dart';
import 'package:finanace_tracker/features/security/presentation/bloc/app_lock_cubit.dart';
import 'package:finanace_tracker/features/security/presentation/lock_screen.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_launcher.dart';
import 'fake_device_auth.dart';
import 'fake_notifications.dart';

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

  FakeDeviceAuth phone() => getIt<DeviceAuthService>() as FakeDeviceAuth;
  final lockScreen = find.byType(LockScreen);

  Future<void> enter(WidgetTester tester, String pin) async {
    for (final digit in pin.split('')) {
      await tester.ensureVisible(find.text(digit));
      await tester.tap(find.text(digit));
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<void> setPin() async => getIt<AppLockRepository>().setPin('2580');

  Future<void> save(String key, Object value) async =>
      getIt<SettingsRepository>().saveSetting(key, '$value');

  Future<void> leaveAndReturn(WidgetTester tester) async {
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pumpAndSettle();
  }

  testWidgets('set a PIN, get locked, and turn the lock off', (tester) async {
    await launch(tester, savedProfile: savedProfile);
    await tapText(tester, 'Settings');
    await tapText(tester, 'App lock and privacy');
    await tapText(tester, 'Lock with a PIN');

    await enter(tester, '1234');
    expect(find.text('This PIN is too easy to guess.'), findsOneWidget);
    await enter(tester, '2580');
    await enter(tester, '2581');
    expect(find.text('The PINs were different. Start again.'), findsOneWidget);
    await enter(tester, '2580');
    await enter(tester, '2580');
    expect(find.text('The app lock is on'), findsOneWidget);
    expect(find.text('Change PIN'), findsOneWidget);

    await leaveAndReturn(tester);
    expect(lockScreen, findsOneWidget);
    expect(find.text('Change PIN'), findsNothing);
    await enter(tester, '1111');
    expect(find.textContaining('Wrong PIN. 4 tries left'), findsOneWidget);
    await enter(tester, '2580');
    expect(lockScreen, findsNothing);
    // Still on the same page.
    expect(find.text('Change PIN'), findsOneWidget);

    await tapText(tester, 'Lock with a PIN');
    expect(find.text('Turn off app lock'), findsOneWidget);
    await enter(tester, '2580');
    expect(find.text('Change PIN'), findsNothing);
    await leaveAndReturn(tester);
    expect(lockScreen, findsNothing);
  });

  testWidgets('starts locked, and back does not go around it', (tester) async {
    final systemCalls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        systemCalls.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await launch(tester, savedProfile: savedProfile, prepare: setPin);
    expect(lockScreen, findsOneWidget);
    expect(find.text('Hello, Ravi'), findsNothing);

    // A tapped reminder opens its page below the lock.
    (getIt<NotificationService>() as FakeNotifications).opened.add('/budgets');
    await tester.pumpAndSettle();
    expect(lockScreen, findsOneWidget);
    expect(find.text('Budgets'), findsNothing);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(lockScreen, findsOneWidget);
    expect(systemCalls, contains('SystemNavigator.pop'));

    await enter(tester, '2580');
    expect(lockScreen, findsNothing);
    expect(find.text('Budgets'), findsWidgets);
  });

  testWidgets('waits after too many wrong PINs', (tester) async {
    await launch(tester, savedProfile: savedProfile, prepare: setPin);
    for (var i = 0; i < 5; i++) {
      await enter(tester, '1111');
    }
    expect(find.textContaining('Too many wrong PINs'), findsOneWidget);
    await enter(tester, '2580');
    expect(lockScreen, findsOneWidget);
  });

  testWidgets('fingerprint or face opens the app', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        await setPin();
        await save(SettingKeys.biometricUnlock, true);
        phone().answer = DeviceAuthResult.cancelled;
      },
    );
    // Asked once by itself, and never with the phone's own PIN.
    expect(phone().prompts, [false]);
    expect(lockScreen, findsOneWidget);

    phone().answer = DeviceAuthResult.success;
    await tester.tap(find.byIcon(Icons.fingerprint_rounded));
    await tester.pumpAndSettle();
    expect(lockScreen, findsNothing);

    await leaveAndReturn(tester);
    expect(phone().prompts, hasLength(3));
    expect(lockScreen, findsNothing);
  });

  testWidgets('turning on fingerprint or face needs it to work', (
    tester,
  ) async {
    await launch(tester, savedProfile: savedProfile, prepare: setPin);
    await enter(tester, '2580');
    await tapText(tester, 'Settings');
    await tapText(tester, 'App lock and privacy');

    bool isOn() => getIt<AppLockCubit>().state.settings.useBiometrics;
    phone().answer = DeviceAuthResult.cancelled;
    await tapText(tester, 'Fingerprint or face');
    expect(isOn(), isFalse);
    phone().answer = DeviceAuthResult.success;
    await tapText(tester, 'Fingerprint or face');
    expect(isOn(), isTrue);
  });

  testWidgets('locks only after the chosen time', (tester) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        await setPin();
        await save(SettingKeys.lockDelay, 5);
        var now = DateTime(2026);
        getIt
          ..unregister<AppLockCubit>()
          ..registerSingleton(
            AppLockCubit(getIt(), getIt(), getIt(), now: () => now),
          )
          ..registerSingleton<void Function(Duration)>(
            (time) => now = now.add(time),
          );
      },
    );
    await enter(tester, '2580');

    Future<void> leaveFor(Duration time) async {
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      getIt<void Function(Duration)>()(time);
      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
    }

    await leaveFor(const Duration(minutes: 4));
    expect(lockScreen, findsNothing);
    await leaveFor(const Duration(minutes: 5));
    expect(lockScreen, findsOneWidget);
  });

  testWidgets('a forgotten PIN erases the data after a question', (
    tester,
  ) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        await _addBank();
        await setPin();
      },
    );
    await tapText(tester, 'Forgot PIN?');
    await tapText(tester, 'Cancel');
    expect(lockScreen, findsOneWidget);
    expect(await _accountCount(), 1);

    await tapText(tester, 'Forgot PIN?');
    await tapText(tester, 'Erase all data');
    expect(lockScreen, findsNothing);
    expect(find.text('Hello, Ravi'), findsOneWidget);
    expect(await _accountCount(), 0);
  });

  testWidgets('a PIN that the phone lost needs the screen lock', (
    tester,
  ) async {
    await launch(
      tester,
      savedProfile: savedProfile,
      prepare: () async {
        await setPin();
        FlutterSecureStorage.setMockInitialValues({});
        phone().answer = DeviceAuthResult.notSetUp;
      },
    );
    await enter(tester, '2580');
    await tapText(tester, 'Use phone screen lock');
    expect(lockScreen, findsOneWidget);

    phone().answer = DeviceAuthResult.success;
    await tapText(tester, 'Use phone screen lock');
    expect(phone().prompts, [true, true]);
    expect(lockScreen, findsNothing);
    expect(getIt<AppLockCubit>().state.settings.isLockOn, isFalse);
  });

  testWidgets('hides amounts', (tester) async {
    await launch(tester, savedProfile: savedProfile, prepare: _addBank);
    expect(find.textContaining('5,000.00'), findsWidgets);
    await tapText(tester, 'Settings');
    await tapText(tester, 'App lock and privacy');
    await tapText(tester, 'Hide amounts');
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tapText(tester, 'Home');
    expect(find.textContaining('5,000.00'), findsNothing);
    expect(find.textContaining('••••'), findsWidgets);
  });
}

Future<void> _addBank() async {
  final result = await getIt<AccountRepository>().createAccount(
    const AccountDraft(
      name: 'Bank',
      type: AccountType.bank,
      openingBalanceMinor: 500000,
      currencyCode: 'INR',
    ),
  );
  expect(result.isSuccess, isTrue);
}

Future<int> _accountCount() async =>
    (await (await getIt<AppDatabase>().connection).query('accounts')).length;

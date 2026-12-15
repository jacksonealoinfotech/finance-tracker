import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/security/redacting_logger.dart';
import 'package:finanace_tracker/core/services/storage/local_storage_service.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/utils/app_date_format.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/profile/data/profile_repository_impl.dart';
import 'package:finanace_tracker/features/profile/domain/user_profile.dart';
import 'package:finanace_tracker/features/profile/presentation/profile_cubit.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/services/payment_reminder_service.dart';
import 'package:finanace_tracker/features/settings/domain/app_preferences.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:finanace_tracker/features/settings/presentation/bloc/preferences_cubit.dart';
import 'package:flutter/material.dart' show ThemeMode, TimeOfDay;
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talker/talker.dart';

import '../../core/database/test_database.dart';
import '../fake_notifications.dart';

void main() {
  late TestDatabase db;

  setUp(() => db = TestDatabase());

  Future<PreferencesCubit> open() async {
    final cubit = PreferencesCubit(db.settings);
    addTearDown(cubit.close);
    await cubit.start().value;
    return cubit;
  }

  group('preferences', () {
    test('are kept for the next start', () async {
      final cubit = await open();
      expect(cubit.state, const AppPreferences());
      await cubit.setThemeMode(ThemeMode.dark).value;
      await cubit.setDateFormat(AppDateFormat.dayFirstNumeric).value;
      await cubit.setReminderTime(const TimeOfDay(hour: 20, minute: 5)).value;

      expect(
        (await open()).state,
        const AppPreferences(
          themeMode: ThemeMode.dark,
          dateFormat: AppDateFormat.dayFirstNumeric,
          reminderTime: TimeOfDay(hour: 20, minute: 5),
        ),
      );
    });

    test('several changes at once all arrive', () async {
      final cubit = await open();
      await Future.wait([
        cubit.setThemeMode(ThemeMode.dark),
        cubit.setThemeMode(ThemeMode.light),
        cubit.setDateFormat(AppDateFormat.yearFirst),
      ]);
      expect(cubit.state.themeMode, ThemeMode.light);
      expect(cubit.state.dateFormat, AppDateFormat.yearFirst);
      expect((await open()).state, cubit.state);
    });

    test('unknown values count as not set', () async {
      for (final (key, value) in [
        (SettingKeys.theme, 'purple'),
        (SettingKeys.dateFormat, ''),
        (SettingKeys.reminderTime, '25:00'),
      ]) {
        await db.settings.saveSetting(key, value).value;
      }
      expect((await open()).state, const AppPreferences());
    });

    test('follow the database, e.g. after a restore or a wipe', () async {
      final cubit = await open();
      await cubit.setThemeMode(ThemeMode.dark).value;
      final reset = cubit.stream.first;
      await db.database.wipeAllData();
      expect((await reset).themeMode, ThemeMode.system);
    });
  });

  test('writes a date in every format', () {
    final date = DateTime(2026, 3, 9, 14, 5);
    expect(
      [
        for (final format in AppDateFormat.values)
          Formatters.formatDate(date, format: format),
      ],
      ['Mar 9, 2026', '9 Mar 2026', '09/03/2026', '03/09/2026', '2026-03-09'],
    );
    expect(
      Formatters.formatDateTime(date, format: AppDateFormat.dayFirst),
      '9 Mar 2026 • 14:05',
    );
  });

  test('reminders move to the chosen time', () async {
    final phone = FakeNotifications();
    final reminders = PaymentReminderService(
      db.schedules,
      db.settings,
      phone,
      RedactingLogger(Talker()),
      db.debts,
      now: () => DateTime(2026, 1, 10, 12),
    );
    final account = await db.addAccount();
    await db.schedules
        .createSchedule(
          RecurringScheduleDraft(
            name: 'Rent',
            type: ScheduleType.expense,
            category: ScheduleCategory.rent,
            amountMinor: 100,
            accountId: account,
            frequency: ScheduleFrequency.yearly,
            startDate: CalendarDate(2026, 1, 20),
          ),
        )
        .value;
    Set<(int, int)> times() => {
      for (final item in phone.scheduled.values) (item.at.hour, item.at.minute),
    };
    await reminders.sync();
    expect(times(), {(9, 0)});

    await (await open())
        .setReminderTime(const TimeOfDay(hour: 19, minute: 30))
        .value;
    final count = phone.scheduled.length;
    await reminders.sync();
    expect(times(), {(19, 30)});
    expect(phone.scheduled, hasLength(count));
  });

  group('currency', () {
    late ProfileCubit profile;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      profile = ProfileCubit(
        ProfileRepositoryImpl(
          DefaultLocalStorageService(
            preferences: await SharedPreferences.getInstance(),
          ),
          db.database,
        ),
        db.accounts,
      );
      addTearDown(profile.close);
      await profile
          .save(
            const UserProfile(
              name: 'Ravi',
              currency: AppCurrency.inr,
              occupation: Occupation.employee,
            ),
          )
          .value;
    });

    Future<Map<String, String>> currencies() async => {
      for (final Account(:name, :currencyCode)
          in await db.accounts.getAccounts(includeInactive: true).value)
        name: currencyCode,
    };

    test('can change together with the accounts in the old one', () async {
      final bank = await db.addAccount(openingBalanceMinor: 5000);
      final hidden = await db.addAccount(name: 'Hidden');
      await db.accounts.setAccountActive(hidden, isActive: false).value;
      await db.addAccount(name: 'Euros', currencyCode: 'EUR');
      expect(await profile.countAccounts(AppCurrency.inr).value, 2);

      await profile
          .changeCurrency(AppCurrency.usd, includeAccounts: true)
          .value;
      expect(await currencies(), {
        'Bank': 'USD',
        'Hidden': 'USD',
        'Euros': 'EUR',
      });
      expect(await db.balance(bank), 5000);
      expect(profile.state?.currency, AppCurrency.usd);
      expect(profile.state?.name, 'Ravi');
    });

    test('can change for new accounts only, and screens reload', () async {
      await db.addAccount();
      final reload = db.database.changes.first;
      await profile
          .changeCurrency(AppCurrency.usd, includeAccounts: false)
          .value;
      await reload;
      expect(await currencies(), {'Bank': 'INR'});
      expect(profile.state?.currency, AppCurrency.usd);
    });

    test('stays the same when the accounts cannot change', () async {
      await db.addAccount();
      await (await db.database.connection).execute(
        'CREATE TRIGGER no_change BEFORE UPDATE ON ${Tables.accounts} '
        "BEGIN SELECT RAISE(ABORT, 'no'); END",
      );
      await profile
          .changeCurrency(AppCurrency.usd, includeAccounts: true)
          .failure;
      expect(profile.state?.currency, AppCurrency.inr);
      expect(await currencies(), {'Bank': 'INR'});
    });
  });
}

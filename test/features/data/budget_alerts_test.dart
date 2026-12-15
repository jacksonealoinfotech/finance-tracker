import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/security/redacting_logger.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';
import 'package:finanace_tracker/features/budgets/domain/services/budget_alert_service.dart';
import 'package:finanace_tracker/features/profile/domain/profile_repository.dart';
import 'package:finanace_tracker/features/profile/domain/user_profile.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:talker/talker.dart';

import '../../core/database/test_database.dart';
import '../fake_notifications.dart';

class _Profiles extends Mock implements ProfileRepository;

class _Profile extends Mock implements UserProfile;

void main() {
  late TestDatabase db;
  late FakeNotifications phone;
  late BudgetAlertService alerts;
  late String bank;
  var now = DateTime(2026, 1, 10, 12);

  setUp(() async {
    now = DateTime(2026, 1, 10, 12);
    db = TestDatabase();
    phone = FakeNotifications();
    bank = await db.addAccount();
    final profile = _Profile();
    when(() => profile.currency).thenReturn(AppCurrency.inr);
    final profiles = _Profiles();
    when(profiles.getProfile).thenReturn(profile);
    alerts = BudgetAlertService(
      db.budgets,
      db.settings,
      profiles,
      phone,
      RedactingLogger(Talker()),
      now: () => now,
    );
  });

  BudgetDraft draft(int amountMinor, {String? categoryId}) => BudgetDraft(
    name: 'Budget',
    amountMinor: amountMinor,
    period: BudgetPeriod.monthly,
    startDate: CalendarDate(2026, 1, 1),
    categoryId: categoryId,
  );

  Future<Budget> addFoodBudget([int amountMinor = 10000]) => db.budgets
      .createBudget(draft(amountMinor, categoryId: DefaultCategoryIds.food))
      .value;

  Future<String> spend(int amountMinor, {CalendarDate? date}) async {
    final saved = await db.transactions
        .createTransaction(
          TransactionDraft(
            type: TransactionType.expense,
            accountId: bank,
            categoryId: DefaultCategoryIds.food,
            amountMinor: amountMinor,
            description: 'Lunch',
            date: date ?? CalendarDate.fromDateTime(now),
          ),
        )
        .value;
    await alerts.sync();
    return saved.id;
  }

  List<String> titles() => [for (final item in phone.shown.values) item.title];

  test('come at 80% and above the limit, once each', () async {
    await addFoodBudget();
    await spend(7999);
    expect(phone.showCount, 0);

    await spend(501);
    final near = phone.shown.values.single;
    expect(near.title, 'Food budget is 85% used');
    expect(near.body, '₹15.00 of ₹100.00 is left this month.');
    expect(near.payload, '/budgets');
    await spend(100);
    expect(phone.showCount, 1);

    await spend(2000);
    final over = phone.shown.values.single;
    expect(over.title, 'Food budget is over the limit');
    expect(over.body, 'You spent ₹106.00 of ₹100.00 this month.');
    await spend(5000);
    expect(phone.showCount, 2);
  });

  test('can hide what they are about', () async {
    await db.settings
        .saveSetting(SettingKeys.hideNotificationDetails, 'true')
        .value;
    await addFoodBudget();
    await spend(8500);
    final alert = phone.shown.values.single;
    expect(alert.title, 'Budget alert');
    expect(alert.body, 'Open the app to see the details.');
  });

  test('going straight over the limit gives one alert', () async {
    await addFoodBudget();
    await db.budgets.createBudget(draft(20000)).value;
    final id = await spend(20000);
    expect(
      titles(),
      unorderedEquals([
        'Food budget is over the limit',
        'Monthly budget is used up',
      ]),
    );
    expect(phone.showCount, 2);

    // Back under the limit, and then over it again.
    await db.transactions.deleteTransaction(id).value;
    await alerts.sync();
    expect(titles(), isEmpty);
    expect(await db.count(Tables.budgetAlerts), 0);
    await spend(11000);
    expect(titles(), ['Food budget is over the limit']);
  });

  test('from over to close says nothing new', () async {
    final budget = await addFoodBudget();
    await spend(11000);
    await db.budgets
        .updateBudget(
          budget.id,
          draft(12000, categoryId: DefaultCategoryIds.food),
        )
        .value;
    await alerts.sync();
    expect(phone.showCount, 1);
    expect(titles(), isEmpty);
    await spend(2000);
    expect(phone.showCount, 2);
  });

  test('are remembered after a restart, and start again each month', () async {
    await addFoodBudget();
    await spend(9000);
    final restarted = BudgetAlertService(
      db.budgets,
      db.settings,
      _Profiles(),
      phone,
      RedactingLogger(Talker()),
      now: () => now,
    );
    await restarted.sync();
    expect(phone.showCount, 1);

    // An old expense that is added later does not matter.
    now = DateTime(2026, 2, 3);
    await spend(50000, date: CalendarDate(2026, 1, 20));
    expect(phone.showCount, 1);
    await spend(9000);
    expect(phone.showCount, 2);
  });

  test('can be switched off, and go away with the budget', () async {
    final budget = await addFoodBudget();
    await db.settings.saveSetting(SettingKeys.budgetAlerts, 'false').value;
    await spend(9000);
    expect(phone.showCount, 0);
    await db.settings.saveSetting(SettingKeys.budgetAlerts, 'true').value;
    await alerts.sync();
    expect(phone.showCount, 1);

    await db.budgets.deleteBudget(budget.id).value;
    expect(await db.count(Tables.budgetAlerts), 0);
  });

  test('follow changes once started, without repeating', () async {
    alerts.start();
    addTearDown(alerts.dispose);
    await addFoodBudget();
    await spend(9000);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await alerts.sync();
    expect(phone.showCount, 1);
  });
}

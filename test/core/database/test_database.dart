import 'package:finanace_tracker/features/schedules/data/recurring_schedule_writer.dart';
import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/error/failure.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/accounts/data/datasources/account_local_data_source.dart';
import 'package:finanace_tracker/features/accounts/data/repositories/account_repository_impl.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/budgets/data/datasources/budget_alert_local_data_source.dart';
import 'package:finanace_tracker/features/budgets/data/datasources/budget_local_data_source.dart';
import 'package:finanace_tracker/features/budgets/data/repositories/budget_repository_impl.dart';
import 'package:finanace_tracker/features/categories/data/datasources/category_local_data_source.dart';
import 'package:finanace_tracker/features/categories/data/repositories/category_repository_impl.dart';
import 'package:finanace_tracker/features/debts/data/datasources/debt_local_data_source.dart';
import 'package:finanace_tracker/features/debts/data/repositories/debt_repository_impl.dart';
import 'package:finanace_tracker/features/family/data/datasources/family_member_local_data_source.dart';
import 'package:finanace_tracker/features/family/data/repositories/family_repository_impl.dart';
import 'package:finanace_tracker/features/goals/data/datasources/savings_goal_local_data_source.dart';
import 'package:finanace_tracker/features/goals/data/repositories/savings_goal_repository_impl.dart';
import 'package:finanace_tracker/features/income/data/datasources/income_source_local_data_source.dart';
import 'package:finanace_tracker/features/income/data/repositories/income_source_repository_impl.dart';
import 'package:finanace_tracker/features/schedules/data/datasources/occurrence_local_data_source.dart';
import 'package:finanace_tracker/features/schedules/data/datasources/recurring_schedule_local_data_source.dart';
import 'package:finanace_tracker/features/schedules/data/repositories/recurring_schedule_repository_impl.dart';
import 'package:finanace_tracker/features/settings/data/datasources/settings_local_data_source.dart';
import 'package:finanace_tracker/features/settings/data/repositories/settings_repository_impl.dart';
import 'package:finanace_tracker/features/transactions/data/datasources/transaction_local_data_source.dart';
import 'package:finanace_tracker/features/transactions/data/repositories/transaction_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// A real SQLite database, normally in memory, with every repository on top of it.
class TestDatabase {
  /// All databases in memory are the same one; a second one needs a [path].
  TestDatabase({this.path = inMemoryDatabasePath}) {
    sqfliteFfiInit();
    addTearDown(database.close);
  }

  final String path;

  late final database = AppDatabase(
    factory: databaseFactoryFfi,
    databasePath: path,
  );

  /// The day that the schedules see as today.
  CalendarDate today = CalendarDate(2026, 1, 10);

  static const _accounts = AccountLocalDataSource();
  static const _categories = CategoryLocalDataSource();
  static const _transactions = TransactionLocalDataSource();
  static const _occurrences = OccurrenceLocalDataSource();

  static const _debtPayments = DebtPaymentLocalDataSource();
  static const _schedules = RecurringScheduleLocalDataSource();

  late final _scheduleWriter = RecurringScheduleWriter(
    _schedules,
    _occurrences,
    today: () => today,
  );
  late final accounts = AccountRepositoryImpl(database, _accounts);
  late final categories = CategoryRepositoryImpl(database, _categories);
  late final incomeSources = IncomeSourceRepositoryImpl(
    database,
    const IncomeSourceLocalDataSource(),
    _accounts,
    _schedules,
    _occurrences,
    _scheduleWriter,
  );
  late final transactions = TransactionRepositoryImpl(
    database,
    _transactions,
    _accounts,
    _occurrences,
    _debtPayments,
  );
  late final family = FamilyRepositoryImpl(
    database,
    const FamilyMemberLocalDataSource(),
  );
  late final debts = DebtRepositoryImpl(
    database,
    const DebtLocalDataSource(),
    _debtPayments,
    _transactions,
    _accounts,
  );
  late final schedules = RecurringScheduleRepositoryImpl(
    database,
    _schedules,
    _occurrences,
    _transactions,
    _accounts,
    _categories,
    _scheduleWriter,
  );
  late final budgets = BudgetRepositoryImpl(
    database,
    const BudgetLocalDataSource(),
    _categories,
    _transactions,
    const BudgetAlertLocalDataSource(),
  );
  late final goals = SavingsGoalRepositoryImpl(
    database,
    const SavingsGoalLocalDataSource(),
    const SavingsContributionLocalDataSource(),
  );
  late final settings = SettingsRepositoryImpl(
    database,
    SettingsLocalDataSource(),
  );

  /// Creates an account and returns its id.
  Future<String> addAccount({
    String name = 'Bank',
    int openingBalanceMinor = 0,
    String currencyCode = 'INR',
  }) async {
    final account = await accounts
        .createAccount(
          AccountDraft(
            name: name,
            type: AccountType.bank,
            openingBalanceMinor: openingBalanceMinor,
            currencyCode: currencyCode,
          ),
        )
        .value;
    return account.id;
  }

  Future<int> balance(String accountId) => accounts.getBalance(accountId).value;

  Future<int> count(String table, {String? where}) async {
    final db = await database.connection;
    final rows = await db.query(table, where: where);
    return rows.length;
  }
}

extension ResultExpectations<T> on Future<Result<T>> {
  /// The data. Fails the test when the result is a failure.
  Future<T> get value async => switch (await this) {
    Success(:final data) => data,
    FailureResult(:final failure) => fail('Unexpected failure: $failure'),
  };

  /// The failure. Fails the test when the call succeeded.
  Future<Failure> get failure async => switch (await this) {
    Success(:final data) => fail('Expected a failure, got: $data'),
    FailureResult(:final failure) => failure,
  };
}

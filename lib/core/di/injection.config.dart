// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format width=80

// **************************************************************************
// InjectableConfigGenerator
// **************************************************************************

// ignore_for_file: type=lint
// coverage:ignore-file

// ignore_for_file: no_leading_underscores_for_library_prefixes

import 'package:connectivity_plus/connectivity_plus.dart' as _i895;
import 'package:get_it/get_it.dart' as _i174;
import 'package:injectable/injectable.dart' as _i526;
import 'package:shared_preferences/shared_preferences.dart' as _i460;
import 'package:talker/talker.dart' as _i993;

import '../../features/accounts/data/datasources/account_local_data_source.dart'
    as _i688;
import '../../features/accounts/data/repositories/account_repository_impl.dart'
    as _i126;
import '../../features/accounts/domain/repositories/account_repository.dart'
    as _i706;
import '../../features/accounts/domain/usecases/get_account_balances.dart'
    as _i429;
import '../../features/accounts/presentation/bloc/account_details_cubit.dart'
    as _i892;
import '../../features/accounts/presentation/bloc/account_form_cubit.dart'
    as _i336;
import '../../features/accounts/presentation/bloc/accounts_cubit.dart' as _i777;
import '../../features/backup/data/backup_folders.dart' as _i507;
import '../../features/backup/data/backup_local_data_source.dart' as _i319;
import '../../features/backup/data/backup_repository_impl.dart' as _i220;
import '../../features/backup/domain/backup_repository.dart' as _i574;
import '../../features/backup/presentation/bloc/backup_cubit.dart' as _i690;
import '../../features/budgets/data/datasources/budget_alert_local_data_source.dart'
    as _i818;
import '../../features/budgets/data/datasources/budget_local_data_source.dart'
    as _i155;
import '../../features/budgets/data/repositories/budget_repository_impl.dart'
    as _i654;
import '../../features/budgets/domain/repositories/budget_repository.dart'
    as _i1021;
import '../../features/budgets/domain/services/budget_alert_service.dart'
    as _i146;
import '../../features/budgets/presentation/bloc/budget_form_cubit.dart'
    as _i600;
import '../../features/budgets/presentation/bloc/budgets_cubit.dart' as _i678;
import '../../features/categories/data/datasources/category_local_data_source.dart'
    as _i390;
import '../../features/categories/data/repositories/category_repository_impl.dart'
    as _i894;
import '../../features/categories/domain/repositories/category_repository.dart'
    as _i266;
import '../../features/categories/presentation/bloc/categories_cubit.dart'
    as _i358;
import '../../features/categories/presentation/bloc/category_form_cubit.dart'
    as _i976;
import '../../features/debts/data/datasources/debt_local_data_source.dart'
    as _i475;
import '../../features/debts/data/repositories/debt_repository_impl.dart'
    as _i140;
import '../../features/debts/domain/repositories/debt_repository.dart' as _i35;
import '../../features/debts/presentation/bloc/debt_details_cubit.dart'
    as _i349;
import '../../features/debts/presentation/bloc/debt_form_cubit.dart' as _i191;
import '../../features/debts/presentation/bloc/debts_cubit.dart' as _i78;
import '../../features/family/data/datasources/family_member_local_data_source.dart'
    as _i1014;
import '../../features/family/data/repositories/family_repository_impl.dart'
    as _i590;
import '../../features/family/domain/repositories/family_repository.dart'
    as _i797;
import '../../features/family/presentation/bloc/family_cubit.dart' as _i620;
import '../../features/family/presentation/bloc/member_details_cubit.dart'
    as _i391;
import '../../features/family/presentation/bloc/member_form_cubit.dart'
    as _i334;
import '../../features/family/presentation/bloc/members_cubit.dart' as _i410;
import '../../features/goals/data/datasources/savings_goal_local_data_source.dart'
    as _i105;
import '../../features/goals/data/repositories/savings_goal_repository_impl.dart'
    as _i827;
import '../../features/goals/domain/repositories/savings_goal_repository.dart'
    as _i444;
import '../../features/goals/presentation/bloc/goal_details_cubit.dart'
    as _i251;
import '../../features/goals/presentation/bloc/goal_form_cubit.dart' as _i236;
import '../../features/goals/presentation/bloc/goals_cubit.dart' as _i331;
import '../../features/home/presentation/bloc/home_cubit.dart' as _i816;
import '../../features/income/data/datasources/income_source_local_data_source.dart'
    as _i62;
import '../../features/income/data/repositories/income_source_repository_impl.dart'
    as _i1022;
import '../../features/income/domain/repositories/income_source_repository.dart'
    as _i61;
import '../../features/income/presentation/bloc/income_overview_cubit.dart'
    as _i496;
import '../../features/income/presentation/bloc/income_plans_cubit.dart'
    as _i932;
import '../../features/income/presentation/bloc/income_source_details_cubit.dart'
    as _i353;
import '../../features/income/presentation/bloc/income_source_form_cubit.dart'
    as _i477;
import '../../features/insights/data/datasources/insights_local_data_source.dart'
    as _i1063;
import '../../features/insights/data/repositories/insights_repository_impl.dart'
    as _i517;
import '../../features/insights/domain/repositories/insights_repository.dart'
    as _i606;
import '../../features/insights/presentation/bloc/insights_cubit.dart' as _i641;
import '../../features/insights/presentation/bloc/suggestions_cubit.dart'
    as _i890;
import '../../features/notifications/presentation/bloc/notifications_cubit.dart'
    as _i66;
import '../../features/profile/data/profile_repository_impl.dart' as _i206;
import '../../features/profile/domain/profile_repository.dart' as _i789;
import '../../features/profile/presentation/profile_cubit.dart' as _i666;
import '../../features/reports/data/reports_repository_impl.dart' as _i476;
import '../../features/reports/domain/reports_repository.dart' as _i828;
import '../../features/reports/presentation/bloc/reports_cubit.dart' as _i833;
import '../../features/schedules/data/datasources/occurrence_local_data_source.dart'
    as _i449;
import '../../features/schedules/data/datasources/recurring_schedule_local_data_source.dart'
    as _i692;
import '../../features/schedules/data/recurring_schedule_writer.dart' as _i759;
import '../../features/schedules/data/repositories/recurring_schedule_repository_impl.dart'
    as _i778;
import '../../features/schedules/domain/repositories/recurring_schedule_repository.dart'
    as _i422;
import '../../features/schedules/domain/services/payment_reminder_service.dart'
    as _i269;
import '../../features/schedules/presentation/bloc/calendar_cubit.dart'
    as _i765;
import '../../features/schedules/presentation/bloc/expense_form_cubit.dart'
    as _i879;
import '../../features/schedules/presentation/bloc/expense_plan_cubit.dart'
    as _i959;
import '../../features/schedules/presentation/bloc/expense_plans_cubit.dart'
    as _i1052;
import '../../features/schedules/presentation/bloc/payment_confirmation_cubit.dart'
    as _i856;
import '../../features/schedules/presentation/bloc/schedule_history_cubit.dart'
    as _i1002;
import '../../features/schedules/presentation/bloc/upcoming_payments_cubit.dart'
    as _i201;
import '../../features/search/domain/search_everything.dart' as _i873;
import '../../features/search/presentation/bloc/search_cubit.dart' as _i79;
import '../../features/security/data/app_lock_repository_impl.dart' as _i557;
import '../../features/security/data/pin_hasher.dart' as _i292;
import '../../features/security/domain/app_lock_repository.dart' as _i966;
import '../../features/security/presentation/bloc/app_lock_cubit.dart' as _i670;
import '../../features/settings/data/datasources/settings_local_data_source.dart'
    as _i599;
import '../../features/settings/data/repositories/settings_repository_impl.dart'
    as _i955;
import '../../features/settings/domain/repositories/settings_repository.dart'
    as _i674;
import '../../features/settings/presentation/bloc/preferences_cubit.dart'
    as _i297;
import '../../features/settings/presentation/bloc/reminder_settings_cubit.dart'
    as _i936;
import '../../features/transactions/data/datasources/transaction_local_data_source.dart'
    as _i371;
import '../../features/transactions/data/repositories/transaction_repository_impl.dart'
    as _i443;
import '../../features/transactions/domain/repositories/transaction_repository.dart'
    as _i421;
import '../../features/transactions/presentation/bloc/transaction_details_cubit.dart'
    as _i752;
import '../../features/transactions/presentation/bloc/transaction_form_cubit.dart'
    as _i315;
import '../../features/transactions/presentation/bloc/transaction_list_cubit.dart'
    as _i480;
import '../../features/transactions/presentation/bloc/transfer_overview_cubit.dart'
    as _i1018;
import '../config/remote_config_hook.dart' as _i5;
import '../database/app_database.dart' as _i982;
import '../network/dio_client.dart' as _i667;
import '../notifications/notification_service.dart' as _i229;
import '../security/device_auth_service.dart' as _i596;
import '../security/device_integrity_service.dart' as _i39;
import '../security/redacting_logger.dart' as _i978;
import '../security/secure_storage_service.dart' as _i812;
import '../security/security_service.dart' as _i383;
import '../security/token_manager.dart' as _i552;
import '../security/token_storage.dart' as _i77;
import '../services/analytics/analytics_service.dart' as _i554;
import '../services/crash/crash_reporting_service.dart' as _i824;
import '../services/files/file_picker_service.dart' as _i360;
import '../services/files/file_share_service.dart' as _i572;
import '../services/permissions/permission_service.dart' as _i202;
import '../services/storage/local_storage_service.dart' as _i684;
import 'modules/network_module.dart' as _i851;
import 'modules/storage_module.dart' as _i148;

extension GetItInjectableX on _i174.GetIt {
  // initializes the registration of main-scope dependencies inside of GetIt
  Future<_i174.GetIt> init({
    String? environment,
    _i526.EnvironmentFilter? environmentFilter,
  }) async {
    final gh = _i526.GetItHelper(this, environment, environmentFilter);
    final networkModule = _$NetworkModule();
    final storageModule = _$StorageModule();
    gh.lazySingleton<_i895.Connectivity>(() => networkModule.connectivity);
    gh.lazySingleton<_i993.Talker>(() => networkModule.talker);
    gh.lazySingleton<_i77.TokenStorage>(() => networkModule.tokenStorage);
    gh.lazySingleton<_i812.SecureStorageService>(
      () => networkModule.secureStorageService,
    );
    gh.lazySingleton<_i39.DeviceIntegrityService>(
      () => networkModule.deviceIntegrityService,
    );
    gh.lazySingleton<_i596.DeviceAuthService>(
      () => networkModule.deviceAuthService,
    );
    gh.lazySingleton<_i5.RemoteConfigHook>(
      () => networkModule.remoteConfigHook,
    );
    gh.lazySingleton<_i202.PermissionService>(
      () => networkModule.permissionService,
    );
    gh.lazySingleton<_i554.AnalyticsService>(
      () => networkModule.analyticsService,
    );
    gh.lazySingleton<_i824.CrashReportingService>(
      () => networkModule.crashReportingService,
    );
    gh.lazySingleton<_i229.NotificationService>(
      () => networkModule.notificationService(),
    );
    await gh.lazySingletonAsync<_i460.SharedPreferences>(
      () => storageModule.sharedPreferences,
      preResolve: true,
    );
    gh.lazySingleton<_i982.AppDatabase>(() => storageModule.appDatabase);
    gh.lazySingleton<_i688.AccountLocalDataSource>(
      () => const _i688.AccountLocalDataSource(),
    );
    gh.lazySingleton<_i319.BackupLocalDataSource>(
      () => const _i319.BackupLocalDataSource(),
    );
    gh.lazySingleton<_i818.BudgetAlertLocalDataSource>(
      () => const _i818.BudgetAlertLocalDataSource(),
    );
    gh.lazySingleton<_i155.BudgetLocalDataSource>(
      () => const _i155.BudgetLocalDataSource(),
    );
    gh.lazySingleton<_i390.CategoryLocalDataSource>(
      () => const _i390.CategoryLocalDataSource(),
    );
    gh.lazySingleton<_i475.DebtLocalDataSource>(
      () => const _i475.DebtLocalDataSource(),
    );
    gh.lazySingleton<_i475.DebtPaymentLocalDataSource>(
      () => const _i475.DebtPaymentLocalDataSource(),
    );
    gh.lazySingleton<_i1014.FamilyMemberLocalDataSource>(
      () => const _i1014.FamilyMemberLocalDataSource(),
    );
    gh.lazySingleton<_i105.SavingsGoalLocalDataSource>(
      () => const _i105.SavingsGoalLocalDataSource(),
    );
    gh.lazySingleton<_i105.SavingsContributionLocalDataSource>(
      () => const _i105.SavingsContributionLocalDataSource(),
    );
    gh.lazySingleton<_i62.IncomeSourceLocalDataSource>(
      () => const _i62.IncomeSourceLocalDataSource(),
    );
    gh.lazySingleton<_i1063.InsightsLocalDataSource>(
      () => const _i1063.InsightsLocalDataSource(),
    );
    gh.lazySingleton<_i449.OccurrenceLocalDataSource>(
      () => const _i449.OccurrenceLocalDataSource(),
    );
    gh.lazySingleton<_i692.RecurringScheduleLocalDataSource>(
      () => const _i692.RecurringScheduleLocalDataSource(),
    );
    gh.lazySingleton<_i292.PinHasher>(() => const _i292.PinHasher());
    gh.lazySingleton<_i599.SettingsLocalDataSource>(
      () => _i599.SettingsLocalDataSource(),
    );
    gh.lazySingleton<_i371.TransactionLocalDataSource>(
      () => const _i371.TransactionLocalDataSource(),
    );
    gh.lazySingleton<_i421.TransactionRepository>(
      () => _i443.TransactionRepositoryImpl(
        gh<_i982.AppDatabase>(),
        gh<_i371.TransactionLocalDataSource>(),
        gh<_i688.AccountLocalDataSource>(),
        gh<_i449.OccurrenceLocalDataSource>(),
        gh<_i475.DebtPaymentLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i759.RecurringScheduleWriter>(
      () => _i759.RecurringScheduleWriter(
        gh<_i692.RecurringScheduleLocalDataSource>(),
        gh<_i449.OccurrenceLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i572.FileShareService>(
      () => const _i572.DefaultFileShareService(),
    );
    gh.lazySingleton<_i1021.BudgetRepository>(
      () => _i654.BudgetRepositoryImpl(
        gh<_i982.AppDatabase>(),
        gh<_i155.BudgetLocalDataSource>(),
        gh<_i390.CategoryLocalDataSource>(),
        gh<_i371.TransactionLocalDataSource>(),
        gh<_i818.BudgetAlertLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i35.DebtRepository>(
      () => _i140.DebtRepositoryImpl(
        gh<_i982.AppDatabase>(),
        gh<_i475.DebtLocalDataSource>(),
        gh<_i475.DebtPaymentLocalDataSource>(),
        gh<_i371.TransactionLocalDataSource>(),
        gh<_i688.AccountLocalDataSource>(),
      ),
    );
    gh.factory<_i480.TransactionListCubit>(
      () => _i480.TransactionListCubit(gh<_i421.TransactionRepository>()),
    );
    gh.lazySingleton<_i444.SavingsGoalRepository>(
      () => _i827.SavingsGoalRepositoryImpl(
        gh<_i982.AppDatabase>(),
        gh<_i105.SavingsGoalLocalDataSource>(),
        gh<_i105.SavingsContributionLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i507.BackupFolders>(
      () => const _i507.DefaultBackupFolders(),
    );
    gh.factory<_i78.DebtsCubit>(
      () => _i78.DebtsCubit(gh<_i35.DebtRepository>()),
    );
    gh.lazySingleton<_i606.InsightsRepository>(
      () => _i517.InsightsRepositoryImpl(
        gh<_i982.AppDatabase>(),
        gh<_i1063.InsightsLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i360.FilePickerService>(
      () => const _i360.DefaultFilePickerService(),
    );
    gh.lazySingleton<_i828.ReportsRepository>(
      () => _i476.ReportsRepositoryImpl(
        gh<_i982.AppDatabase>(),
        gh<_i1063.InsightsLocalDataSource>(),
        gh<_i371.TransactionLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i978.RedactingLogger>(
      () => networkModule.redactingLogger(gh<_i993.Talker>()),
    );
    gh.lazySingleton<_i61.IncomeSourceRepository>(
      () => _i1022.IncomeSourceRepositoryImpl(
        gh<_i982.AppDatabase>(),
        gh<_i62.IncomeSourceLocalDataSource>(),
        gh<_i688.AccountLocalDataSource>(),
        gh<_i692.RecurringScheduleLocalDataSource>(),
        gh<_i449.OccurrenceLocalDataSource>(),
        gh<_i759.RecurringScheduleWriter>(),
      ),
    );
    gh.factory<_i331.GoalsCubit>(
      () => _i331.GoalsCubit(gh<_i444.SavingsGoalRepository>()),
    );
    gh.lazySingleton<_i966.AppLockRepository>(
      () => _i557.AppLockRepositoryImpl(
        gh<_i982.AppDatabase>(),
        gh<_i599.SettingsLocalDataSource>(),
        gh<_i812.SecureStorageService>(),
        gh<_i292.PinHasher>(),
        gh<_i978.RedactingLogger>(),
      ),
    );
    gh.factoryParam<_i251.GoalDetailsCubit, String, dynamic>(
      (_id, _) =>
          _i251.GoalDetailsCubit(gh<_i444.SavingsGoalRepository>(), _id),
    );
    gh.lazySingleton<_i797.FamilyRepository>(
      () => _i590.FamilyRepositoryImpl(
        gh<_i982.AppDatabase>(),
        gh<_i1014.FamilyMemberLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i674.SettingsRepository>(
      () => _i955.SettingsRepositoryImpl(
        gh<_i982.AppDatabase>(),
        gh<_i599.SettingsLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i706.AccountRepository>(
      () => _i126.AccountRepositoryImpl(
        gh<_i982.AppDatabase>(),
        gh<_i688.AccountLocalDataSource>(),
      ),
    );
    gh.lazySingleton<_i422.RecurringScheduleRepository>(
      () => _i778.RecurringScheduleRepositoryImpl(
        gh<_i982.AppDatabase>(),
        gh<_i692.RecurringScheduleLocalDataSource>(),
        gh<_i449.OccurrenceLocalDataSource>(),
        gh<_i371.TransactionLocalDataSource>(),
        gh<_i688.AccountLocalDataSource>(),
        gh<_i390.CategoryLocalDataSource>(),
        gh<_i759.RecurringScheduleWriter>(),
      ),
    );
    gh.factoryParam<_i236.GoalFormCubit, String?, dynamic>(
      (_goalId, _) =>
          _i236.GoalFormCubit(gh<_i444.SavingsGoalRepository>(), _goalId),
    );
    gh.factoryParam<_i353.IncomeSourceDetailsCubit, String, dynamic>(
      (_id, _) => _i353.IncomeSourceDetailsCubit(
        gh<_i61.IncomeSourceRepository>(),
        _id,
      ),
    );
    gh.factory<_i932.IncomePlansCubit>(
      () => _i932.IncomePlansCubit(gh<_i61.IncomeSourceRepository>()),
    );
    gh.lazySingleton<_i552.TokenManager>(
      () => networkModule.tokenManager(
        gh<_i77.TokenStorage>(),
        gh<_i460.SharedPreferences>(),
      ),
    );
    gh.factory<_i936.ReminderSettingsCubit>(
      () => _i936.ReminderSettingsCubit(
        gh<_i674.SettingsRepository>(),
        gh<_i229.NotificationService>(),
      ),
    );
    gh.factory<_i201.UpcomingPaymentsCubit>(
      () => _i201.UpcomingPaymentsCubit(
        gh<_i422.RecurringScheduleRepository>(),
        gh<_i674.SettingsRepository>(),
      ),
    );
    gh.lazySingleton<_i297.PreferencesCubit>(
      () => _i297.PreferencesCubit(gh<_i674.SettingsRepository>()),
    );
    gh.lazySingleton<_i684.LocalStorageService>(
      () => storageModule.localStorageService(gh<_i460.SharedPreferences>()),
    );
    gh.lazySingleton<_i266.CategoryRepository>(
      () => _i894.CategoryRepositoryImpl(
        gh<_i982.AppDatabase>(),
        gh<_i390.CategoryLocalDataSource>(),
      ),
    );
    gh.factoryParam<_i336.AccountFormCubit, String?, dynamic>(
      (_accountId, _) =>
          _i336.AccountFormCubit(gh<_i706.AccountRepository>(), _accountId),
    );
    gh.factory<_i765.CalendarCubit>(
      () => _i765.CalendarCubit(
        gh<_i422.RecurringScheduleRepository>(),
        gh<_i421.TransactionRepository>(),
      ),
    );
    gh.factoryParam<_i1052.ExpensePlansCubit, bool, dynamic>(
      (_isEmi, _) => _i1052.ExpensePlansCubit(
        gh<_i422.RecurringScheduleRepository>(),
        _isEmi,
      ),
    );
    gh.factory<_i1018.TransferOverviewCubit>(
      () => _i1018.TransferOverviewCubit(
        gh<_i421.TransactionRepository>(),
        gh<_i706.AccountRepository>(),
      ),
    );
    gh.lazySingleton<_i667.DioClient>(
      () => networkModule.dioClient(
        gh<_i895.Connectivity>(),
        gh<_i978.RedactingLogger>(),
        gh<_i552.TokenManager>(),
      ),
    );
    gh.factoryParam<_i349.DebtDetailsCubit, String, dynamic>(
      (_id, _) => _i349.DebtDetailsCubit(
        gh<_i35.DebtRepository>(),
        gh<_i706.AccountRepository>(),
        _id,
      ),
    );
    gh.factoryParam<_i879.ExpenseFormCubit, String?, dynamic>(
      (_id, _) => _i879.ExpenseFormCubit(
        gh<_i422.RecurringScheduleRepository>(),
        gh<_i706.AccountRepository>(),
        gh<_i266.CategoryRepository>(),
        gh<_i797.FamilyRepository>(),
        gh<_i229.NotificationService>(),
        _id,
      ),
    );
    gh.factoryParam<_i856.PaymentConfirmationCubit, String, dynamic>(
      (_id, _) => _i856.PaymentConfirmationCubit(
        gh<_i422.RecurringScheduleRepository>(),
        gh<_i706.AccountRepository>(),
        _id,
      ),
    );
    gh.factoryParam<_i334.MemberFormCubit, String?, dynamic>(
      (_id, _) => _i334.MemberFormCubit(gh<_i797.FamilyRepository>(), _id),
    );
    gh.factory<_i429.GetAccountBalances>(
      () => _i429.GetAccountBalances(gh<_i706.AccountRepository>()),
    );
    gh.factory<_i777.AccountsCubit>(
      () => _i777.AccountsCubit(
        gh<_i706.AccountRepository>(),
        gh<_i429.GetAccountBalances>(),
      ),
    );
    gh.factory<_i496.IncomeOverviewCubit>(
      () => _i496.IncomeOverviewCubit(
        gh<_i421.TransactionRepository>(),
        gh<_i422.RecurringScheduleRepository>(),
        gh<_i429.GetAccountBalances>(),
      ),
    );
    gh.factoryParam<_i976.CategoryFormCubit, String?, dynamic>(
      (_categoryId, _) =>
          _i976.CategoryFormCubit(gh<_i266.CategoryRepository>(), _categoryId),
    );
    gh.factory<_i410.MembersCubit>(
      () => _i410.MembersCubit(gh<_i797.FamilyRepository>()),
    );
    gh.factoryParam<_i959.ExpensePlanCubit, String, dynamic>(
      (_id, _) =>
          _i959.ExpensePlanCubit(gh<_i422.RecurringScheduleRepository>(), _id),
    );
    gh.factoryParam<_i1002.ScheduleHistoryCubit, String, dynamic>(
      (_id, _) => _i1002.ScheduleHistoryCubit(
        gh<_i422.RecurringScheduleRepository>(),
        _id,
      ),
    );
    gh.factoryParam<_i892.AccountDetailsCubit, String, dynamic>(
      (_id, _) => _i892.AccountDetailsCubit(gh<_i706.AccountRepository>(), _id),
    );
    gh.factoryParam<_i315.TransactionFormCubit, String?, dynamic>(
      (_id, _) => _i315.TransactionFormCubit(
        gh<_i421.TransactionRepository>(),
        gh<_i429.GetAccountBalances>(),
        gh<_i266.CategoryRepository>(),
        gh<_i61.IncomeSourceRepository>(),
        gh<_i797.FamilyRepository>(),
        _id,
      ),
    );
    gh.lazySingleton<_i789.ProfileRepository>(
      () => _i206.ProfileRepositoryImpl(
        gh<_i684.LocalStorageService>(),
        gh<_i982.AppDatabase>(),
      ),
    );
    gh.factoryParam<_i391.MemberDetailsCubit, String, dynamic>(
      (_id, _) => _i391.MemberDetailsCubit(
        gh<_i797.FamilyRepository>(),
        gh<_i789.ProfileRepository>(),
        _id,
      ),
    );
    gh.factoryParam<_i477.IncomeSourceFormCubit, String?, dynamic>(
      (_id, _) => _i477.IncomeSourceFormCubit(
        gh<_i61.IncomeSourceRepository>(),
        gh<_i706.AccountRepository>(),
        gh<_i797.FamilyRepository>(),
        gh<_i229.NotificationService>(),
        _id,
      ),
    );
    gh.lazySingleton<_i269.PaymentReminderService>(
      () => _i269.PaymentReminderService(
        gh<_i422.RecurringScheduleRepository>(),
        gh<_i674.SettingsRepository>(),
        gh<_i229.NotificationService>(),
        gh<_i978.RedactingLogger>(),
        gh<_i35.DebtRepository>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.factory<_i358.CategoriesCubit>(
      () => _i358.CategoriesCubit(gh<_i266.CategoryRepository>()),
    );
    gh.factory<_i66.NotificationsCubit>(
      () => _i66.NotificationsCubit(
        gh<_i422.RecurringScheduleRepository>(),
        gh<_i1021.BudgetRepository>(),
        gh<_i789.ProfileRepository>(),
        gh<_i35.DebtRepository>(),
      ),
    );
    gh.factoryParam<_i600.BudgetFormCubit, String?, dynamic>(
      (_budgetId, _) => _i600.BudgetFormCubit(
        gh<_i1021.BudgetRepository>(),
        gh<_i266.CategoryRepository>(),
        gh<_i229.NotificationService>(),
        _budgetId,
      ),
    );
    gh.factory<_i816.HomeCubit>(
      () => _i816.HomeCubit(
        gh<_i421.TransactionRepository>(),
        gh<_i422.RecurringScheduleRepository>(),
        gh<_i429.GetAccountBalances>(),
        gh<_i35.DebtRepository>(),
      ),
    );
    gh.factory<_i620.FamilyCubit>(
      () => _i620.FamilyCubit(
        gh<_i797.FamilyRepository>(),
        gh<_i789.ProfileRepository>(),
      ),
    );
    gh.lazySingleton<_i666.ProfileCubit>(
      () => _i666.ProfileCubit(
        gh<_i789.ProfileRepository>(),
        gh<_i706.AccountRepository>(),
      ),
    );
    gh.factory<_i833.ReportsCubit>(
      () => _i833.ReportsCubit(
        gh<_i828.ReportsRepository>(),
        gh<_i789.ProfileRepository>(),
        gh<_i572.FileShareService>(),
      ),
    );
    gh.lazySingleton<_i574.BackupRepository>(
      () => _i220.BackupRepositoryImpl(
        gh<_i982.AppDatabase>(),
        gh<_i319.BackupLocalDataSource>(),
        gh<_i599.SettingsLocalDataSource>(),
        gh<_i789.ProfileRepository>(),
        gh<_i507.BackupFolders>(),
      ),
    );
    gh.lazySingleton<_i146.BudgetAlertService>(
      () => _i146.BudgetAlertService(
        gh<_i1021.BudgetRepository>(),
        gh<_i674.SettingsRepository>(),
        gh<_i789.ProfileRepository>(),
        gh<_i229.NotificationService>(),
        gh<_i978.RedactingLogger>(),
      ),
      dispose: (i) => i.dispose(),
    );
    gh.factoryParam<_i752.TransactionDetailsCubit, String, dynamic>(
      (_id, _) => _i752.TransactionDetailsCubit(
        gh<_i421.TransactionRepository>(),
        gh<_i429.GetAccountBalances>(),
        _id,
      ),
    );
    gh.factory<_i890.SuggestionsCubit>(
      () => _i890.SuggestionsCubit(
        gh<_i606.InsightsRepository>(),
        gh<_i422.RecurringScheduleRepository>(),
        gh<_i429.GetAccountBalances>(),
        gh<_i789.ProfileRepository>(),
      ),
    );
    gh.factory<_i873.SearchEverything>(
      () => _i873.SearchEverything(
        gh<_i421.TransactionRepository>(),
        gh<_i266.CategoryRepository>(),
        gh<_i429.GetAccountBalances>(),
        gh<_i422.RecurringScheduleRepository>(),
        gh<_i35.DebtRepository>(),
        gh<_i797.FamilyRepository>(),
      ),
    );
    gh.factoryParam<_i191.DebtFormCubit, String?, dynamic>(
      (_id, _) => _i191.DebtFormCubit(
        gh<_i35.DebtRepository>(),
        gh<_i706.AccountRepository>(),
        gh<_i797.FamilyRepository>(),
        gh<_i789.ProfileRepository>(),
        gh<_i229.NotificationService>(),
        _id,
      ),
    );
    gh.factory<_i641.InsightsCubit>(
      () => _i641.InsightsCubit(
        gh<_i606.InsightsRepository>(),
        gh<_i789.ProfileRepository>(),
      ),
    );
    gh.factory<_i678.BudgetsCubit>(
      () => _i678.BudgetsCubit(
        gh<_i1021.BudgetRepository>(),
        gh<_i789.ProfileRepository>(),
      ),
    );
    gh.lazySingleton<_i383.SecurityService>(
      () => networkModule.securityService(
        gh<_i552.TokenManager>(),
        gh<_i812.SecureStorageService>(),
        gh<_i982.AppDatabase>(),
        gh<_i574.BackupRepository>(),
      ),
    );
    gh.factory<_i79.SearchCubit>(
      () => _i79.SearchCubit(
        gh<_i421.TransactionRepository>(),
        gh<_i873.SearchEverything>(),
      ),
    );
    gh.factory<_i690.BackupCubit>(
      () => _i690.BackupCubit(
        gh<_i574.BackupRepository>(),
        gh<_i360.FilePickerService>(),
        gh<_i666.ProfileCubit>(),
        gh<_i229.NotificationService>(),
      ),
    );
    gh.lazySingleton<_i670.AppLockCubit>(
      () => _i670.AppLockCubit(
        gh<_i966.AppLockRepository>(),
        gh<_i596.DeviceAuthService>(),
        gh<_i383.SecurityService>(),
      ),
    );
    return this;
  }
}

class _$NetworkModule extends _i851.NetworkModule {}

class _$StorageModule extends _i148.StorageModule {}

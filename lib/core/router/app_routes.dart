import 'package:finanace_tracker/features/family/presentation/member_details_screen.dart';
import 'package:finanace_tracker/features/family/presentation/member_form_screen.dart';
import 'package:finanace_tracker/features/family/presentation/family_screen.dart';
import 'package:finanace_tracker/features/debts/presentation/debt_payment_screen.dart';
import 'package:finanace_tracker/features/debts/presentation/debt_details_screen.dart';
import 'package:finanace_tracker/features/debts/presentation/debt_form_screen.dart';
import 'package:finanace_tracker/features/debts/presentation/debts_screen.dart';
import 'package:finanace_tracker/features/insights/presentation/savings_rate_screen.dart';
import 'package:finanace_tracker/features/emi/presentation/emi_form_screen.dart';
import 'package:finanace_tracker/features/recurring/presentation/recurring_expense_form_screen.dart';
import 'package:finanace_tracker/features/schedules/presentation/expense_plan_screen.dart';
import 'package:finanace_tracker/features/schedules/presentation/schedule_history_screen.dart';
import 'package:finanace_tracker/core/responsive/adaptive_scaffold.dart';
import 'package:finanace_tracker/core/security/security_check_screen.dart';
import 'package:finanace_tracker/core/widgets/demo/login_screen.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/presentation/account_details_screen.dart';
import 'package:finanace_tracker/features/accounts/presentation/account_form_screen.dart';
import 'package:finanace_tracker/features/accounts/presentation/accounts_screen.dart';
import 'package:finanace_tracker/features/backup/presentation/backup_screen.dart';
import 'package:finanace_tracker/features/budgets/presentation/budget_form_screen.dart';
import 'package:finanace_tracker/features/budgets/presentation/budgets_screen.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/categories/presentation/categories_screen.dart';
import 'package:finanace_tracker/features/categories/presentation/category_form_screen.dart';
import 'package:finanace_tracker/features/emi/presentation/emi_overview_screen.dart';
import 'package:finanace_tracker/features/goals/presentation/add_contribution_screen.dart';
import 'package:finanace_tracker/features/goals/presentation/goal_details_screen.dart';
import 'package:finanace_tracker/features/goals/presentation/goal_form_screen.dart';
import 'package:finanace_tracker/features/goals/presentation/goals_screen.dart';
import 'package:finanace_tracker/features/home/presentation/home_screen.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/income/presentation/income_source_details_screen.dart';
import 'package:finanace_tracker/features/income/presentation/income_source_form_screen.dart';
import 'package:finanace_tracker/features/income/presentation/income_history_screen.dart';
import 'package:finanace_tracker/features/income/presentation/income_overview_screen.dart';
import 'package:finanace_tracker/features/income/presentation/income_sources_screen.dart';
import 'package:finanace_tracker/features/income/presentation/salary_schedule_screen.dart';
import 'package:finanace_tracker/features/insights/presentation/category_analysis_screen.dart';
import 'package:finanace_tracker/features/insights/presentation/spending_patterns_screen.dart';
import 'package:finanace_tracker/features/insights/presentation/financial_insights_screen.dart';
import 'package:finanace_tracker/features/insights/presentation/income_analysis_screen.dart';
import 'package:finanace_tracker/features/insights/presentation/insights_screen.dart';
import 'package:finanace_tracker/features/insights/presentation/monthly_comparison_screen.dart';
import 'package:finanace_tracker/features/notifications/presentation/notifications_screen.dart';
import 'package:finanace_tracker/features/onboarding/presentation/get_started_screen.dart';
import 'package:finanace_tracker/features/onboarding/presentation/onboarding_screen.dart';
import 'package:finanace_tracker/features/profile/presentation/profile_form_screen.dart';
import 'package:finanace_tracker/features/recurring/presentation/recurring_expenses_screen.dart';
import 'package:finanace_tracker/features/reports/presentation/reports_screen.dart';
import 'package:finanace_tracker/features/schedules/presentation/financial_calendar_screen.dart';
import 'package:finanace_tracker/features/schedules/presentation/payment_confirmation_screen.dart';
import 'package:finanace_tracker/features/schedules/presentation/schedules_screen.dart';
import 'package:finanace_tracker/features/schedules/presentation/upcoming_payments_screen.dart';
import 'package:finanace_tracker/features/search/presentation/search_screen.dart';
import 'package:finanace_tracker/features/security/presentation/app_lock_screen.dart';
import 'package:finanace_tracker/features/security/presentation/pin_screen.dart';
import 'package:finanace_tracker/features/settings/presentation/about_screen.dart';
import 'package:finanace_tracker/features/settings/presentation/preferences_screen.dart';
import 'package:finanace_tracker/features/settings/presentation/settings_screen.dart';
import 'package:finanace_tracker/features/splash/presentation/splash_screen.dart';
import 'package:finanace_tracker/features/transactions/presentation/transaction_details_screen.dart';
import 'package:finanace_tracker/features/transactions/presentation/transaction_form_screen.dart';
import 'package:finanace_tracker/features/transactions/presentation/transactions_screen.dart';
import 'package:finanace_tracker/features/transactions/presentation/transfer_history_screen.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

part 'app_routes.g.dart';

@TypedGoRoute<SplashRoute>(path: '/splash')
class SplashRoute extends GoRouteData with $SplashRoute {
  const SplashRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const SplashScreen();
}

/// First-launch details form.
@TypedGoRoute<SetupRoute>(path: '/setup')
class SetupRoute extends GoRouteData with $SetupRoute {
  const SetupRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ProfileFormScreen();
}

@TypedGoRoute<EditProfileRoute>(path: '/profile')
class EditProfileRoute extends GoRouteData with $EditProfileRoute {
  const EditProfileRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ProfileFormScreen(isEditing: true);
}

@TypedGoRoute<LoginRoute>(path: '/login')
class LoginRoute extends GoRouteData with $LoginRoute {
  const LoginRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const LoginScreen();
}

@TypedGoRoute<SecurityCheckRoute>(path: '/security-check')
class SecurityCheckRoute extends GoRouteData with $SecurityCheckRoute {
  const SecurityCheckRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const SecurityCheckScreen();
}

// Full-screen pages. They open above the bottom navigation from any tab, and
// going back returns to that tab. Fixed paths must come before `:id` paths.

@TypedGoRoute<AppLockRoute>(path: '/app-lock')
class AppLockRoute extends GoRouteData with $AppLockRoute {
  const AppLockRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const AppLockScreen();
}

/// Sets or changes the PIN, or turns the app lock off with [turnOff].
@TypedGoRoute<PinRoute>(path: '/app-lock/pin')
class PinRoute extends GoRouteData with $PinRoute {
  const PinRoute({this.turnOff = false});

  final bool turnOff;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      PinScreen(turnOff: turnOff);
}

@TypedGoRoute<OnboardingRoute>(path: '/onboarding')
class OnboardingRoute extends GoRouteData with $OnboardingRoute {
  const OnboardingRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const OnboardingScreen();
}

@TypedGoRoute<GetStartedRoute>(path: '/get-started')
class GetStartedRoute extends GoRouteData with $GetStartedRoute {
  const GetStartedRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const GetStartedScreen();
}

@TypedGoRoute<AddTransactionRoute>(path: '/transactions/new')
class AddTransactionRoute extends GoRouteData with $AddTransactionRoute {
  const AddTransactionRoute({this.incomeSourceId});

  /// Fills in a new income from this source.
  final String? incomeSourceId;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      TransactionFormScreen(incomeSourceId: incomeSourceId);
}

@TypedGoRoute<TransactionDetailsRoute>(path: '/transactions/:id')
class TransactionDetailsRoute extends GoRouteData
    with $TransactionDetailsRoute {
  const TransactionDetailsRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      TransactionDetailsScreen(transactionId: id);
}

@TypedGoRoute<EditTransactionRoute>(path: '/transactions/:id/edit')
class EditTransactionRoute extends GoRouteData with $EditTransactionRoute {
  const EditTransactionRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      TransactionFormScreen(transactionId: id);
}

@TypedGoRoute<CategoriesRoute>(path: '/categories')
class CategoriesRoute extends GoRouteData with $CategoriesRoute {
  const CategoriesRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const CategoriesScreen();
}

@TypedGoRoute<AddCategoryRoute>(path: '/categories/new')
class AddCategoryRoute extends GoRouteData with $AddCategoryRoute {
  const AddCategoryRoute({this.type});

  /// The type to start with.
  final CategoryType? type;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      CategoryFormScreen(initialType: type);
}

@TypedGoRoute<EditCategoryRoute>(path: '/categories/:id/edit')
class EditCategoryRoute extends GoRouteData with $EditCategoryRoute {
  const EditCategoryRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      CategoryFormScreen(categoryId: id);
}

@TypedGoRoute<AccountsRoute>(path: '/accounts')
class AccountsRoute extends GoRouteData with $AccountsRoute {
  const AccountsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const AccountsScreen();
}

@TypedGoRoute<AddAccountRoute>(path: '/accounts/new')
class AddAccountRoute extends GoRouteData with $AddAccountRoute {
  const AddAccountRoute({this.type});

  /// The type to start with.
  final AccountType? type;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      AccountFormScreen(initialType: type);
}

@TypedGoRoute<AccountDetailsRoute>(path: '/accounts/:id')
class AccountDetailsRoute extends GoRouteData with $AccountDetailsRoute {
  const AccountDetailsRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      AccountDetailsScreen(accountId: id);
}

@TypedGoRoute<EditAccountRoute>(path: '/accounts/:id/edit')
class EditAccountRoute extends GoRouteData with $EditAccountRoute {
  const EditAccountRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      AccountFormScreen(accountId: id);
}

@TypedGoRoute<TransferRoute>(path: '/transfer')
class TransferRoute extends GoRouteData with $TransferRoute {
  const TransferRoute({this.fromAccountId});

  final String? fromAccountId;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      TransactionFormScreen.transfer(fromAccountId: fromAccountId);
}

@TypedGoRoute<TransfersRoute>(path: '/transfers')
class TransfersRoute extends GoRouteData with $TransfersRoute {
  const TransfersRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const TransferHistoryScreen();
}

@TypedGoRoute<IncomeOverviewRoute>(path: '/income')
class IncomeOverviewRoute extends GoRouteData with $IncomeOverviewRoute {
  const IncomeOverviewRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const IncomeOverviewScreen();
}

@TypedGoRoute<IncomeSourcesRoute>(path: '/income/sources')
class IncomeSourcesRoute extends GoRouteData with $IncomeSourcesRoute {
  const IncomeSourcesRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const IncomeSourcesScreen();
}

@TypedGoRoute<AddIncomeSourceRoute>(path: '/income/sources/new')
class AddIncomeSourceRoute extends GoRouteData with $AddIncomeSourceRoute {
  const AddIncomeSourceRoute({this.type});

  /// The type to start with.
  final IncomeSourceType? type;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      IncomeSourceFormScreen(initialType: type);
}

@TypedGoRoute<IncomeSourceDetailsRoute>(path: '/income/sources/:id')
class IncomeSourceDetailsRoute extends GoRouteData
    with $IncomeSourceDetailsRoute {
  const IncomeSourceDetailsRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      IncomeSourceDetailsScreen(sourceId: id);
}

@TypedGoRoute<EditIncomeSourceRoute>(path: '/income/sources/:id/edit')
class EditIncomeSourceRoute extends GoRouteData with $EditIncomeSourceRoute {
  const EditIncomeSourceRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      IncomeSourceFormScreen(sourceId: id);
}

@TypedGoRoute<SalaryScheduleRoute>(path: '/income/salary')
class SalaryScheduleRoute extends GoRouteData with $SalaryScheduleRoute {
  const SalaryScheduleRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const SalaryScheduleScreen();
}

@TypedGoRoute<IncomeHistoryRoute>(path: '/income/history')
class IncomeHistoryRoute extends GoRouteData with $IncomeHistoryRoute {
  const IncomeHistoryRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const IncomeHistoryScreen();
}

@TypedGoRoute<EmiOverviewRoute>(path: '/emi')
class EmiOverviewRoute extends GoRouteData with $EmiOverviewRoute {
  const EmiOverviewRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const EmiOverviewScreen();
}

@TypedGoRoute<AddEmiRoute>(path: '/emi/new')
class AddEmiRoute extends GoRouteData with $AddEmiRoute {
  const AddEmiRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const EmiFormScreen();
}

@TypedGoRoute<EmiDetailsRoute>(path: '/emi/:id')
class EmiDetailsRoute extends GoRouteData with $EmiDetailsRoute {
  const EmiDetailsRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      ExpensePlanScreen(scheduleId: id, isEmi: true);
}

@TypedGoRoute<EditEmiRoute>(path: '/emi/:id/edit')
class EditEmiRoute extends GoRouteData with $EditEmiRoute {
  const EditEmiRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      EmiFormScreen(scheduleId: id);
}

@TypedGoRoute<RecurringExpensesRoute>(path: '/recurring')
class RecurringExpensesRoute extends GoRouteData with $RecurringExpensesRoute {
  const RecurringExpensesRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const RecurringExpensesScreen();
}

@TypedGoRoute<AddRecurringExpenseRoute>(path: '/recurring/new')
class AddRecurringExpenseRoute extends GoRouteData
    with $AddRecurringExpenseRoute {
  const AddRecurringExpenseRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const RecurringExpenseFormScreen();
}

@TypedGoRoute<RecurringExpenseDetailsRoute>(path: '/recurring/:id')
class RecurringExpenseDetailsRoute extends GoRouteData
    with $RecurringExpenseDetailsRoute {
  const RecurringExpenseDetailsRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      ExpensePlanScreen(scheduleId: id, isEmi: false);
}

@TypedGoRoute<EditRecurringExpenseRoute>(path: '/recurring/:id/edit')
class EditRecurringExpenseRoute extends GoRouteData
    with $EditRecurringExpenseRoute {
  const EditRecurringExpenseRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      RecurringExpenseFormScreen(scheduleId: id);
}

/// Every payment of one EMI or recurring expense.
@TypedGoRoute<ScheduleHistoryRoute>(path: '/schedules/:id/payments')
class ScheduleHistoryRoute extends GoRouteData with $ScheduleHistoryRoute {
  const ScheduleHistoryRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      ScheduleHistoryScreen(scheduleId: id);
}

@TypedGoRoute<UpcomingPaymentsRoute>(path: '/payments')
class UpcomingPaymentsRoute extends GoRouteData with $UpcomingPaymentsRoute {
  const UpcomingPaymentsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const UpcomingPaymentsScreen();
}

/// Confirms that a scheduled expense was paid or an expected income arrived.
@TypedGoRoute<PaymentConfirmationRoute>(path: '/payments/:id/confirm')
class PaymentConfirmationRoute extends GoRouteData
    with $PaymentConfirmationRoute {
  const PaymentConfirmationRoute({required this.id});

  /// The id of the scheduled occurrence.
  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      PaymentConfirmationScreen(occurrenceId: id);
}

@TypedGoRoute<FinancialCalendarRoute>(path: '/calendar')
class FinancialCalendarRoute extends GoRouteData with $FinancialCalendarRoute {
  const FinancialCalendarRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const FinancialCalendarScreen();
}

@TypedGoRoute<IncomeAnalysisRoute>(path: '/insights/income')
class IncomeAnalysisRoute extends GoRouteData with $IncomeAnalysisRoute {
  const IncomeAnalysisRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const IncomeAnalysisScreen();
}

@TypedGoRoute<SpendingPatternsRoute>(path: '/insights/spending')
class SpendingPatternsRoute extends GoRouteData with $SpendingPatternsRoute {
  const SpendingPatternsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const SpendingPatternsScreen();
}

@TypedGoRoute<CategoryAnalysisRoute>(path: '/insights/categories')
class CategoryAnalysisRoute extends GoRouteData with $CategoryAnalysisRoute {
  const CategoryAnalysisRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const CategoryAnalysisScreen();
}

@TypedGoRoute<MonthlyComparisonRoute>(path: '/insights/monthly')
class MonthlyComparisonRoute extends GoRouteData with $MonthlyComparisonRoute {
  const MonthlyComparisonRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const MonthlyComparisonScreen();
}

@TypedGoRoute<SavingsRateRoute>(path: '/insights/savings')
class SavingsRateRoute extends GoRouteData with $SavingsRateRoute {
  const SavingsRateRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const SavingsRateScreen();
}

@TypedGoRoute<FinancialInsightsRoute>(path: '/insights/tips')
class FinancialInsightsRoute extends GoRouteData with $FinancialInsightsRoute {
  const FinancialInsightsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const FinancialInsightsScreen();
}

@TypedGoRoute<BudgetsRoute>(path: '/budgets')
class BudgetsRoute extends GoRouteData with $BudgetsRoute {
  const BudgetsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const BudgetsScreen();
}

@TypedGoRoute<AddBudgetRoute>(path: '/budgets/new')
class AddBudgetRoute extends GoRouteData with $AddBudgetRoute {
  const AddBudgetRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const BudgetFormScreen();
}

@TypedGoRoute<EditBudgetRoute>(path: '/budgets/:id/edit')
class EditBudgetRoute extends GoRouteData with $EditBudgetRoute {
  const EditBudgetRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      BudgetFormScreen(budgetId: id);
}

@TypedGoRoute<GoalsRoute>(path: '/goals')
class GoalsRoute extends GoRouteData with $GoalsRoute {
  const GoalsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const GoalsScreen();
}

@TypedGoRoute<AddGoalRoute>(path: '/goals/new')
class AddGoalRoute extends GoRouteData with $AddGoalRoute {
  const AddGoalRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const GoalFormScreen();
}

@TypedGoRoute<GoalDetailsRoute>(path: '/goals/:id')
class GoalDetailsRoute extends GoRouteData with $GoalDetailsRoute {
  const GoalDetailsRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      GoalDetailsScreen(goalId: id);
}

@TypedGoRoute<EditGoalRoute>(path: '/goals/:id/edit')
class EditGoalRoute extends GoRouteData with $EditGoalRoute {
  const EditGoalRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      GoalFormScreen(goalId: id);
}

@TypedGoRoute<AddContributionRoute>(path: '/goals/:id/add-money')
class AddContributionRoute extends GoRouteData with $AddContributionRoute {
  const AddContributionRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      AddContributionScreen(goalId: id);
}

@TypedGoRoute<DebtsRoute>(path: '/debts')
class DebtsRoute extends GoRouteData with $DebtsRoute {
  const DebtsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const DebtsScreen();
}

@TypedGoRoute<AddDebtRoute>(path: '/debts/new')
class AddDebtRoute extends GoRouteData with $AddDebtRoute {
  const AddDebtRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const DebtFormScreen();
}

@TypedGoRoute<DebtDetailsRoute>(path: '/debts/:id')
class DebtDetailsRoute extends GoRouteData with $DebtDetailsRoute {
  const DebtDetailsRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      DebtDetailsScreen(debtId: id);
}

@TypedGoRoute<EditDebtRoute>(path: '/debts/:id/edit')
class EditDebtRoute extends GoRouteData with $EditDebtRoute {
  const EditDebtRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      DebtFormScreen(debtId: id);
}

@TypedGoRoute<AddDebtPaymentRoute>(path: '/debts/:id/pay')
class AddDebtPaymentRoute extends GoRouteData with $AddDebtPaymentRoute {
  const AddDebtPaymentRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      DebtPaymentScreen(debtId: id);
}

@TypedGoRoute<FamilyRoute>(path: '/family')
class FamilyRoute extends GoRouteData with $FamilyRoute {
  const FamilyRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const FamilyScreen();
}

@TypedGoRoute<AddMemberRoute>(path: '/family/new')
class AddMemberRoute extends GoRouteData with $AddMemberRoute {
  const AddMemberRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const MemberFormScreen();
}

/// The id is that of a member, or `selfMemberId` for the user.
@TypedGoRoute<MemberDetailsRoute>(path: '/family/:id')
class MemberDetailsRoute extends GoRouteData with $MemberDetailsRoute {
  const MemberDetailsRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      MemberDetailsScreen(memberId: id);
}

@TypedGoRoute<EditMemberRoute>(path: '/family/:id/edit')
class EditMemberRoute extends GoRouteData with $EditMemberRoute {
  const EditMemberRoute({required this.id});

  final String id;

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      MemberFormScreen(memberId: id);
}

@TypedGoRoute<NotificationsRoute>(path: '/notifications')
class NotificationsRoute extends GoRouteData with $NotificationsRoute {
  const NotificationsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const NotificationsScreen();
}

@TypedGoRoute<SearchRoute>(path: '/search')
class SearchRoute extends GoRouteData with $SearchRoute {
  const SearchRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const SearchScreen();
}

@TypedGoRoute<ReportsRoute>(path: '/reports')
class ReportsRoute extends GoRouteData with $ReportsRoute {
  const ReportsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const ReportsScreen();
}

@TypedGoRoute<BackupRoute>(path: '/backup')
class BackupRoute extends GoRouteData with $BackupRoute {
  const BackupRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const BackupScreen();
}

@TypedGoRoute<PreferencesRoute>(path: '/preferences')
class PreferencesRoute extends GoRouteData with $PreferencesRoute {
  const PreferencesRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const PreferencesScreen();
}

@TypedGoRoute<AboutRoute>(path: '/about')
class AboutRoute extends GoRouteData with $AboutRoute {
  const AboutRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const AboutScreen();
}

// Bottom navigation tabs.

@TypedStatefulShellRoute<AppShellRouteData>(
  branches: <TypedStatefulShellBranch<StatefulShellBranchData>>[
    TypedStatefulShellBranch<HomeBranchData>(
      routes: <TypedRoute<RouteData>>[TypedGoRoute<HomeRoute>(path: '/')],
    ),
    TypedStatefulShellBranch<TransactionsBranchData>(
      routes: <TypedRoute<RouteData>>[
        TypedGoRoute<TransactionsRoute>(path: '/transactions'),
      ],
    ),
    TypedStatefulShellBranch<SchedulesBranchData>(
      routes: <TypedRoute<RouteData>>[
        TypedGoRoute<SchedulesRoute>(path: '/schedules'),
      ],
    ),
    TypedStatefulShellBranch<InsightsBranchData>(
      routes: <TypedRoute<RouteData>>[
        TypedGoRoute<InsightsRoute>(path: '/insights'),
      ],
    ),
    TypedStatefulShellBranch<SettingsBranchData>(
      routes: <TypedRoute<RouteData>>[
        TypedGoRoute<SettingsRoute>(path: '/settings'),
      ],
    ),
  ],
)
class AppShellRouteData extends StatefulShellRouteData {
  const AppShellRouteData();

  @override
  Widget builder(
    BuildContext context,
    GoRouterState state,
    StatefulNavigationShell navigationShell,
  ) {
    return AdaptiveNavigationScaffold(
      selectedIndex: navigationShell.currentIndex,
      onDestinationSelected: (index) {
        navigationShell.goBranch(
          index,
          initialLocation: index == navigationShell.currentIndex,
        );
      },
      destinations: const [
        AdaptiveNavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home_rounded),
          label: 'Home',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.receipt_long_outlined),
          selectedIcon: Icon(Icons.receipt_long_rounded),
          label: 'Transactions',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.event_note_outlined),
          selectedIcon: Icon(Icons.event_note_rounded),
          label: 'Schedules',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.insights_outlined),
          selectedIcon: Icon(Icons.insights_rounded),
          label: 'Insights',
        ),
        AdaptiveNavigationDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings_rounded),
          label: 'Settings',
        ),
      ],
      body: navigationShell,
    );
  }
}

class HomeBranchData extends StatefulShellBranchData {
  const HomeBranchData();
}

class TransactionsBranchData extends StatefulShellBranchData {
  const TransactionsBranchData();
}

class SchedulesBranchData extends StatefulShellBranchData {
  const SchedulesBranchData();
}

class InsightsBranchData extends StatefulShellBranchData {
  const InsightsBranchData();
}

class SettingsBranchData extends StatefulShellBranchData {
  const SettingsBranchData();
}

class HomeRoute extends GoRouteData with $HomeRoute {
  const HomeRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) => const HomeScreen();
}

class TransactionsRoute extends GoRouteData with $TransactionsRoute {
  const TransactionsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const TransactionsScreen();
}

class SchedulesRoute extends GoRouteData with $SchedulesRoute {
  const SchedulesRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const SchedulesScreen();
}

class InsightsRoute extends GoRouteData with $InsightsRoute {
  const InsightsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const InsightsScreen();
}

class SettingsRoute extends GoRouteData with $SettingsRoute {
  const SettingsRoute();

  @override
  Widget build(BuildContext context, GoRouterState state) =>
      const SettingsScreen();
}

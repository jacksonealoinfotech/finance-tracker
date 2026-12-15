// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
  $splashRoute,
  $setupRoute,
  $editProfileRoute,
  $loginRoute,
  $securityCheckRoute,
  $appLockRoute,
  $pinRoute,
  $onboardingRoute,
  $getStartedRoute,
  $addTransactionRoute,
  $transactionDetailsRoute,
  $editTransactionRoute,
  $categoriesRoute,
  $addCategoryRoute,
  $editCategoryRoute,
  $accountsRoute,
  $addAccountRoute,
  $accountDetailsRoute,
  $editAccountRoute,
  $transferRoute,
  $transfersRoute,
  $incomeOverviewRoute,
  $incomeSourcesRoute,
  $addIncomeSourceRoute,
  $incomeSourceDetailsRoute,
  $editIncomeSourceRoute,
  $salaryScheduleRoute,
  $incomeHistoryRoute,
  $emiOverviewRoute,
  $addEmiRoute,
  $emiDetailsRoute,
  $editEmiRoute,
  $recurringExpensesRoute,
  $addRecurringExpenseRoute,
  $recurringExpenseDetailsRoute,
  $editRecurringExpenseRoute,
  $scheduleHistoryRoute,
  $upcomingPaymentsRoute,
  $paymentConfirmationRoute,
  $financialCalendarRoute,
  $incomeAnalysisRoute,
  $spendingPatternsRoute,
  $categoryAnalysisRoute,
  $monthlyComparisonRoute,
  $savingsRateRoute,
  $financialInsightsRoute,
  $budgetsRoute,
  $addBudgetRoute,
  $editBudgetRoute,
  $goalsRoute,
  $addGoalRoute,
  $goalDetailsRoute,
  $editGoalRoute,
  $addContributionRoute,
  $debtsRoute,
  $addDebtRoute,
  $debtDetailsRoute,
  $editDebtRoute,
  $addDebtPaymentRoute,
  $familyRoute,
  $addMemberRoute,
  $memberDetailsRoute,
  $editMemberRoute,
  $notificationsRoute,
  $searchRoute,
  $reportsRoute,
  $backupRoute,
  $preferencesRoute,
  $aboutRoute,
  $appShellRouteData,
];

RouteBase get $splashRoute => GoRouteData.$route(
  path: '/splash',
  hasOverriddenOnExit: false,
  factory: $SplashRoute._fromState,
);

mixin $SplashRoute on GoRouteData {
  static SplashRoute _fromState(GoRouterState state) => const SplashRoute();

  @override
  String get location => GoRouteData.$location('/splash');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $setupRoute => GoRouteData.$route(
  path: '/setup',
  hasOverriddenOnExit: false,
  factory: $SetupRoute._fromState,
);

mixin $SetupRoute on GoRouteData {
  static SetupRoute _fromState(GoRouterState state) => const SetupRoute();

  @override
  String get location => GoRouteData.$location('/setup');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $editProfileRoute => GoRouteData.$route(
  path: '/profile',
  hasOverriddenOnExit: false,
  factory: $EditProfileRoute._fromState,
);

mixin $EditProfileRoute on GoRouteData {
  static EditProfileRoute _fromState(GoRouterState state) =>
      const EditProfileRoute();

  @override
  String get location => GoRouteData.$location('/profile');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $loginRoute => GoRouteData.$route(
  path: '/login',
  hasOverriddenOnExit: false,
  factory: $LoginRoute._fromState,
);

mixin $LoginRoute on GoRouteData {
  static LoginRoute _fromState(GoRouterState state) => const LoginRoute();

  @override
  String get location => GoRouteData.$location('/login');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $securityCheckRoute => GoRouteData.$route(
  path: '/security-check',
  hasOverriddenOnExit: false,
  factory: $SecurityCheckRoute._fromState,
);

mixin $SecurityCheckRoute on GoRouteData {
  static SecurityCheckRoute _fromState(GoRouterState state) =>
      const SecurityCheckRoute();

  @override
  String get location => GoRouteData.$location('/security-check');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $appLockRoute => GoRouteData.$route(
  path: '/app-lock',
  hasOverriddenOnExit: false,
  factory: $AppLockRoute._fromState,
);

mixin $AppLockRoute on GoRouteData {
  static AppLockRoute _fromState(GoRouterState state) => const AppLockRoute();

  @override
  String get location => GoRouteData.$location('/app-lock');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $pinRoute => GoRouteData.$route(
  path: '/app-lock/pin',
  hasOverriddenOnExit: false,
  factory: $PinRoute._fromState,
);

mixin $PinRoute on GoRouteData {
  static PinRoute _fromState(GoRouterState state) => PinRoute(
    turnOff:
        _$convertMapValue(
          'turn-off',
          state.uri.queryParameters,
          _$boolConverter,
        ) ??
        false,
  );

  PinRoute get _self => this as PinRoute;

  @override
  String get location => GoRouteData.$location(
    '/app-lock/pin',
    queryParams: {
      if (_self.turnOff != false) 'turn-off': _self.turnOff.toString(),
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

T? _$convertMapValue<T>(
  String key,
  Map<String, String> map,
  T? Function(String) converter,
) {
  final value = map[key];
  return value == null ? null : converter(value);
}

bool _$boolConverter(String value) {
  switch (value) {
    case 'true':
      return true;
    case 'false':
      return false;
    default:
      throw UnsupportedError('Cannot convert "$value" into a bool.');
  }
}

RouteBase get $onboardingRoute => GoRouteData.$route(
  path: '/onboarding',
  hasOverriddenOnExit: false,
  factory: $OnboardingRoute._fromState,
);

mixin $OnboardingRoute on GoRouteData {
  static OnboardingRoute _fromState(GoRouterState state) =>
      const OnboardingRoute();

  @override
  String get location => GoRouteData.$location('/onboarding');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $getStartedRoute => GoRouteData.$route(
  path: '/get-started',
  hasOverriddenOnExit: false,
  factory: $GetStartedRoute._fromState,
);

mixin $GetStartedRoute on GoRouteData {
  static GetStartedRoute _fromState(GoRouterState state) =>
      const GetStartedRoute();

  @override
  String get location => GoRouteData.$location('/get-started');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $addTransactionRoute => GoRouteData.$route(
  path: '/transactions/new',
  hasOverriddenOnExit: false,
  factory: $AddTransactionRoute._fromState,
);

mixin $AddTransactionRoute on GoRouteData {
  static AddTransactionRoute _fromState(GoRouterState state) =>
      AddTransactionRoute(
        incomeSourceId: state.uri.queryParameters['income-source-id'],
      );

  AddTransactionRoute get _self => this as AddTransactionRoute;

  @override
  String get location => GoRouteData.$location(
    '/transactions/new',
    queryParams: {
      if (_self.incomeSourceId != null)
        'income-source-id': _self.incomeSourceId,
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $transactionDetailsRoute => GoRouteData.$route(
  path: '/transactions/:id',
  hasOverriddenOnExit: false,
  factory: $TransactionDetailsRoute._fromState,
);

mixin $TransactionDetailsRoute on GoRouteData {
  static TransactionDetailsRoute _fromState(GoRouterState state) =>
      TransactionDetailsRoute(id: state.pathParameters['id']!);

  TransactionDetailsRoute get _self => this as TransactionDetailsRoute;

  @override
  String get location =>
      GoRouteData.$location('/transactions/${Uri.encodeComponent(_self.id)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $editTransactionRoute => GoRouteData.$route(
  path: '/transactions/:id/edit',
  hasOverriddenOnExit: false,
  factory: $EditTransactionRoute._fromState,
);

mixin $EditTransactionRoute on GoRouteData {
  static EditTransactionRoute _fromState(GoRouterState state) =>
      EditTransactionRoute(id: state.pathParameters['id']!);

  EditTransactionRoute get _self => this as EditTransactionRoute;

  @override
  String get location => GoRouteData.$location(
    '/transactions/${Uri.encodeComponent(_self.id)}/edit',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $categoriesRoute => GoRouteData.$route(
  path: '/categories',
  hasOverriddenOnExit: false,
  factory: $CategoriesRoute._fromState,
);

mixin $CategoriesRoute on GoRouteData {
  static CategoriesRoute _fromState(GoRouterState state) =>
      const CategoriesRoute();

  @override
  String get location => GoRouteData.$location('/categories');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $addCategoryRoute => GoRouteData.$route(
  path: '/categories/new',
  hasOverriddenOnExit: false,
  factory: $AddCategoryRoute._fromState,
);

mixin $AddCategoryRoute on GoRouteData {
  static AddCategoryRoute _fromState(GoRouterState state) => AddCategoryRoute(
    type: _$convertMapValue(
      'type',
      state.uri.queryParameters,
      _$CategoryTypeEnumMap._$fromName,
    ),
  );

  AddCategoryRoute get _self => this as AddCategoryRoute;

  @override
  String get location => GoRouteData.$location(
    '/categories/new',
    queryParams: {
      if (_self.type != null) 'type': _$CategoryTypeEnumMap[_self.type!],
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

const _$CategoryTypeEnumMap = {
  CategoryType.income: 'income',
  CategoryType.expense: 'expense',
};

extension<T extends Enum> on Map<T, String> {
  T? _$fromName(String? value) =>
      entries.where((element) => element.value == value).firstOrNull?.key;
}

RouteBase get $editCategoryRoute => GoRouteData.$route(
  path: '/categories/:id/edit',
  hasOverriddenOnExit: false,
  factory: $EditCategoryRoute._fromState,
);

mixin $EditCategoryRoute on GoRouteData {
  static EditCategoryRoute _fromState(GoRouterState state) =>
      EditCategoryRoute(id: state.pathParameters['id']!);

  EditCategoryRoute get _self => this as EditCategoryRoute;

  @override
  String get location => GoRouteData.$location(
    '/categories/${Uri.encodeComponent(_self.id)}/edit',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $accountsRoute => GoRouteData.$route(
  path: '/accounts',
  hasOverriddenOnExit: false,
  factory: $AccountsRoute._fromState,
);

mixin $AccountsRoute on GoRouteData {
  static AccountsRoute _fromState(GoRouterState state) => const AccountsRoute();

  @override
  String get location => GoRouteData.$location('/accounts');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $addAccountRoute => GoRouteData.$route(
  path: '/accounts/new',
  hasOverriddenOnExit: false,
  factory: $AddAccountRoute._fromState,
);

mixin $AddAccountRoute on GoRouteData {
  static AddAccountRoute _fromState(GoRouterState state) => AddAccountRoute(
    type: _$convertMapValue(
      'type',
      state.uri.queryParameters,
      _$AccountTypeEnumMap._$fromName,
    ),
  );

  AddAccountRoute get _self => this as AddAccountRoute;

  @override
  String get location => GoRouteData.$location(
    '/accounts/new',
    queryParams: {
      if (_self.type != null) 'type': _$AccountTypeEnumMap[_self.type!],
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

const _$AccountTypeEnumMap = {
  AccountType.cash: 'cash',
  AccountType.bank: 'bank',
  AccountType.savings: 'savings',
  AccountType.creditCard: 'credit-card',
  AccountType.other: 'other',
};

RouteBase get $accountDetailsRoute => GoRouteData.$route(
  path: '/accounts/:id',
  hasOverriddenOnExit: false,
  factory: $AccountDetailsRoute._fromState,
);

mixin $AccountDetailsRoute on GoRouteData {
  static AccountDetailsRoute _fromState(GoRouterState state) =>
      AccountDetailsRoute(id: state.pathParameters['id']!);

  AccountDetailsRoute get _self => this as AccountDetailsRoute;

  @override
  String get location =>
      GoRouteData.$location('/accounts/${Uri.encodeComponent(_self.id)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $editAccountRoute => GoRouteData.$route(
  path: '/accounts/:id/edit',
  hasOverriddenOnExit: false,
  factory: $EditAccountRoute._fromState,
);

mixin $EditAccountRoute on GoRouteData {
  static EditAccountRoute _fromState(GoRouterState state) =>
      EditAccountRoute(id: state.pathParameters['id']!);

  EditAccountRoute get _self => this as EditAccountRoute;

  @override
  String get location =>
      GoRouteData.$location('/accounts/${Uri.encodeComponent(_self.id)}/edit');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $transferRoute => GoRouteData.$route(
  path: '/transfer',
  hasOverriddenOnExit: false,
  factory: $TransferRoute._fromState,
);

mixin $TransferRoute on GoRouteData {
  static TransferRoute _fromState(GoRouterState state) => TransferRoute(
    fromAccountId: state.uri.queryParameters['from-account-id'],
  );

  TransferRoute get _self => this as TransferRoute;

  @override
  String get location => GoRouteData.$location(
    '/transfer',
    queryParams: {
      if (_self.fromAccountId != null) 'from-account-id': _self.fromAccountId,
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $transfersRoute => GoRouteData.$route(
  path: '/transfers',
  hasOverriddenOnExit: false,
  factory: $TransfersRoute._fromState,
);

mixin $TransfersRoute on GoRouteData {
  static TransfersRoute _fromState(GoRouterState state) =>
      const TransfersRoute();

  @override
  String get location => GoRouteData.$location('/transfers');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $incomeOverviewRoute => GoRouteData.$route(
  path: '/income',
  hasOverriddenOnExit: false,
  factory: $IncomeOverviewRoute._fromState,
);

mixin $IncomeOverviewRoute on GoRouteData {
  static IncomeOverviewRoute _fromState(GoRouterState state) =>
      const IncomeOverviewRoute();

  @override
  String get location => GoRouteData.$location('/income');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $incomeSourcesRoute => GoRouteData.$route(
  path: '/income/sources',
  hasOverriddenOnExit: false,
  factory: $IncomeSourcesRoute._fromState,
);

mixin $IncomeSourcesRoute on GoRouteData {
  static IncomeSourcesRoute _fromState(GoRouterState state) =>
      const IncomeSourcesRoute();

  @override
  String get location => GoRouteData.$location('/income/sources');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $addIncomeSourceRoute => GoRouteData.$route(
  path: '/income/sources/new',
  hasOverriddenOnExit: false,
  factory: $AddIncomeSourceRoute._fromState,
);

mixin $AddIncomeSourceRoute on GoRouteData {
  static AddIncomeSourceRoute _fromState(GoRouterState state) =>
      AddIncomeSourceRoute(
        type: _$convertMapValue(
          'type',
          state.uri.queryParameters,
          _$IncomeSourceTypeEnumMap._$fromName,
        ),
      );

  AddIncomeSourceRoute get _self => this as AddIncomeSourceRoute;

  @override
  String get location => GoRouteData.$location(
    '/income/sources/new',
    queryParams: {
      if (_self.type != null) 'type': _$IncomeSourceTypeEnumMap[_self.type!],
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

const _$IncomeSourceTypeEnumMap = {
  IncomeSourceType.salary: 'salary',
  IncomeSourceType.project: 'project',
  IncomeSourceType.freelance: 'freelance',
  IncomeSourceType.business: 'business',
  IncomeSourceType.other: 'other',
};

RouteBase get $incomeSourceDetailsRoute => GoRouteData.$route(
  path: '/income/sources/:id',
  hasOverriddenOnExit: false,
  factory: $IncomeSourceDetailsRoute._fromState,
);

mixin $IncomeSourceDetailsRoute on GoRouteData {
  static IncomeSourceDetailsRoute _fromState(GoRouterState state) =>
      IncomeSourceDetailsRoute(id: state.pathParameters['id']!);

  IncomeSourceDetailsRoute get _self => this as IncomeSourceDetailsRoute;

  @override
  String get location =>
      GoRouteData.$location('/income/sources/${Uri.encodeComponent(_self.id)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $editIncomeSourceRoute => GoRouteData.$route(
  path: '/income/sources/:id/edit',
  hasOverriddenOnExit: false,
  factory: $EditIncomeSourceRoute._fromState,
);

mixin $EditIncomeSourceRoute on GoRouteData {
  static EditIncomeSourceRoute _fromState(GoRouterState state) =>
      EditIncomeSourceRoute(id: state.pathParameters['id']!);

  EditIncomeSourceRoute get _self => this as EditIncomeSourceRoute;

  @override
  String get location => GoRouteData.$location(
    '/income/sources/${Uri.encodeComponent(_self.id)}/edit',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $salaryScheduleRoute => GoRouteData.$route(
  path: '/income/salary',
  hasOverriddenOnExit: false,
  factory: $SalaryScheduleRoute._fromState,
);

mixin $SalaryScheduleRoute on GoRouteData {
  static SalaryScheduleRoute _fromState(GoRouterState state) =>
      const SalaryScheduleRoute();

  @override
  String get location => GoRouteData.$location('/income/salary');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $incomeHistoryRoute => GoRouteData.$route(
  path: '/income/history',
  hasOverriddenOnExit: false,
  factory: $IncomeHistoryRoute._fromState,
);

mixin $IncomeHistoryRoute on GoRouteData {
  static IncomeHistoryRoute _fromState(GoRouterState state) =>
      const IncomeHistoryRoute();

  @override
  String get location => GoRouteData.$location('/income/history');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $emiOverviewRoute => GoRouteData.$route(
  path: '/emi',
  hasOverriddenOnExit: false,
  factory: $EmiOverviewRoute._fromState,
);

mixin $EmiOverviewRoute on GoRouteData {
  static EmiOverviewRoute _fromState(GoRouterState state) =>
      const EmiOverviewRoute();

  @override
  String get location => GoRouteData.$location('/emi');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $addEmiRoute => GoRouteData.$route(
  path: '/emi/new',
  hasOverriddenOnExit: false,
  factory: $AddEmiRoute._fromState,
);

mixin $AddEmiRoute on GoRouteData {
  static AddEmiRoute _fromState(GoRouterState state) => const AddEmiRoute();

  @override
  String get location => GoRouteData.$location('/emi/new');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $emiDetailsRoute => GoRouteData.$route(
  path: '/emi/:id',
  hasOverriddenOnExit: false,
  factory: $EmiDetailsRoute._fromState,
);

mixin $EmiDetailsRoute on GoRouteData {
  static EmiDetailsRoute _fromState(GoRouterState state) =>
      EmiDetailsRoute(id: state.pathParameters['id']!);

  EmiDetailsRoute get _self => this as EmiDetailsRoute;

  @override
  String get location =>
      GoRouteData.$location('/emi/${Uri.encodeComponent(_self.id)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $editEmiRoute => GoRouteData.$route(
  path: '/emi/:id/edit',
  hasOverriddenOnExit: false,
  factory: $EditEmiRoute._fromState,
);

mixin $EditEmiRoute on GoRouteData {
  static EditEmiRoute _fromState(GoRouterState state) =>
      EditEmiRoute(id: state.pathParameters['id']!);

  EditEmiRoute get _self => this as EditEmiRoute;

  @override
  String get location =>
      GoRouteData.$location('/emi/${Uri.encodeComponent(_self.id)}/edit');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $recurringExpensesRoute => GoRouteData.$route(
  path: '/recurring',
  hasOverriddenOnExit: false,
  factory: $RecurringExpensesRoute._fromState,
);

mixin $RecurringExpensesRoute on GoRouteData {
  static RecurringExpensesRoute _fromState(GoRouterState state) =>
      const RecurringExpensesRoute();

  @override
  String get location => GoRouteData.$location('/recurring');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $addRecurringExpenseRoute => GoRouteData.$route(
  path: '/recurring/new',
  hasOverriddenOnExit: false,
  factory: $AddRecurringExpenseRoute._fromState,
);

mixin $AddRecurringExpenseRoute on GoRouteData {
  static AddRecurringExpenseRoute _fromState(GoRouterState state) =>
      const AddRecurringExpenseRoute();

  @override
  String get location => GoRouteData.$location('/recurring/new');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $recurringExpenseDetailsRoute => GoRouteData.$route(
  path: '/recurring/:id',
  hasOverriddenOnExit: false,
  factory: $RecurringExpenseDetailsRoute._fromState,
);

mixin $RecurringExpenseDetailsRoute on GoRouteData {
  static RecurringExpenseDetailsRoute _fromState(GoRouterState state) =>
      RecurringExpenseDetailsRoute(id: state.pathParameters['id']!);

  RecurringExpenseDetailsRoute get _self =>
      this as RecurringExpenseDetailsRoute;

  @override
  String get location =>
      GoRouteData.$location('/recurring/${Uri.encodeComponent(_self.id)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $editRecurringExpenseRoute => GoRouteData.$route(
  path: '/recurring/:id/edit',
  hasOverriddenOnExit: false,
  factory: $EditRecurringExpenseRoute._fromState,
);

mixin $EditRecurringExpenseRoute on GoRouteData {
  static EditRecurringExpenseRoute _fromState(GoRouterState state) =>
      EditRecurringExpenseRoute(id: state.pathParameters['id']!);

  EditRecurringExpenseRoute get _self => this as EditRecurringExpenseRoute;

  @override
  String get location =>
      GoRouteData.$location('/recurring/${Uri.encodeComponent(_self.id)}/edit');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $scheduleHistoryRoute => GoRouteData.$route(
  path: '/schedules/:id/payments',
  hasOverriddenOnExit: false,
  factory: $ScheduleHistoryRoute._fromState,
);

mixin $ScheduleHistoryRoute on GoRouteData {
  static ScheduleHistoryRoute _fromState(GoRouterState state) =>
      ScheduleHistoryRoute(id: state.pathParameters['id']!);

  ScheduleHistoryRoute get _self => this as ScheduleHistoryRoute;

  @override
  String get location => GoRouteData.$location(
    '/schedules/${Uri.encodeComponent(_self.id)}/payments',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $upcomingPaymentsRoute => GoRouteData.$route(
  path: '/payments',
  hasOverriddenOnExit: false,
  factory: $UpcomingPaymentsRoute._fromState,
);

mixin $UpcomingPaymentsRoute on GoRouteData {
  static UpcomingPaymentsRoute _fromState(GoRouterState state) =>
      const UpcomingPaymentsRoute();

  @override
  String get location => GoRouteData.$location('/payments');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $paymentConfirmationRoute => GoRouteData.$route(
  path: '/payments/:id/confirm',
  hasOverriddenOnExit: false,
  factory: $PaymentConfirmationRoute._fromState,
);

mixin $PaymentConfirmationRoute on GoRouteData {
  static PaymentConfirmationRoute _fromState(GoRouterState state) =>
      PaymentConfirmationRoute(id: state.pathParameters['id']!);

  PaymentConfirmationRoute get _self => this as PaymentConfirmationRoute;

  @override
  String get location => GoRouteData.$location(
    '/payments/${Uri.encodeComponent(_self.id)}/confirm',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $financialCalendarRoute => GoRouteData.$route(
  path: '/calendar',
  hasOverriddenOnExit: false,
  factory: $FinancialCalendarRoute._fromState,
);

mixin $FinancialCalendarRoute on GoRouteData {
  static FinancialCalendarRoute _fromState(GoRouterState state) =>
      const FinancialCalendarRoute();

  @override
  String get location => GoRouteData.$location('/calendar');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $incomeAnalysisRoute => GoRouteData.$route(
  path: '/insights/income',
  hasOverriddenOnExit: false,
  factory: $IncomeAnalysisRoute._fromState,
);

mixin $IncomeAnalysisRoute on GoRouteData {
  static IncomeAnalysisRoute _fromState(GoRouterState state) =>
      const IncomeAnalysisRoute();

  @override
  String get location => GoRouteData.$location('/insights/income');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $spendingPatternsRoute => GoRouteData.$route(
  path: '/insights/spending',
  hasOverriddenOnExit: false,
  factory: $SpendingPatternsRoute._fromState,
);

mixin $SpendingPatternsRoute on GoRouteData {
  static SpendingPatternsRoute _fromState(GoRouterState state) =>
      const SpendingPatternsRoute();

  @override
  String get location => GoRouteData.$location('/insights/spending');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $categoryAnalysisRoute => GoRouteData.$route(
  path: '/insights/categories',
  hasOverriddenOnExit: false,
  factory: $CategoryAnalysisRoute._fromState,
);

mixin $CategoryAnalysisRoute on GoRouteData {
  static CategoryAnalysisRoute _fromState(GoRouterState state) =>
      const CategoryAnalysisRoute();

  @override
  String get location => GoRouteData.$location('/insights/categories');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $monthlyComparisonRoute => GoRouteData.$route(
  path: '/insights/monthly',
  hasOverriddenOnExit: false,
  factory: $MonthlyComparisonRoute._fromState,
);

mixin $MonthlyComparisonRoute on GoRouteData {
  static MonthlyComparisonRoute _fromState(GoRouterState state) =>
      const MonthlyComparisonRoute();

  @override
  String get location => GoRouteData.$location('/insights/monthly');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $savingsRateRoute => GoRouteData.$route(
  path: '/insights/savings',
  hasOverriddenOnExit: false,
  factory: $SavingsRateRoute._fromState,
);

mixin $SavingsRateRoute on GoRouteData {
  static SavingsRateRoute _fromState(GoRouterState state) =>
      const SavingsRateRoute();

  @override
  String get location => GoRouteData.$location('/insights/savings');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $financialInsightsRoute => GoRouteData.$route(
  path: '/insights/tips',
  hasOverriddenOnExit: false,
  factory: $FinancialInsightsRoute._fromState,
);

mixin $FinancialInsightsRoute on GoRouteData {
  static FinancialInsightsRoute _fromState(GoRouterState state) =>
      const FinancialInsightsRoute();

  @override
  String get location => GoRouteData.$location('/insights/tips');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $budgetsRoute => GoRouteData.$route(
  path: '/budgets',
  hasOverriddenOnExit: false,
  factory: $BudgetsRoute._fromState,
);

mixin $BudgetsRoute on GoRouteData {
  static BudgetsRoute _fromState(GoRouterState state) => const BudgetsRoute();

  @override
  String get location => GoRouteData.$location('/budgets');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $addBudgetRoute => GoRouteData.$route(
  path: '/budgets/new',
  hasOverriddenOnExit: false,
  factory: $AddBudgetRoute._fromState,
);

mixin $AddBudgetRoute on GoRouteData {
  static AddBudgetRoute _fromState(GoRouterState state) =>
      const AddBudgetRoute();

  @override
  String get location => GoRouteData.$location('/budgets/new');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $editBudgetRoute => GoRouteData.$route(
  path: '/budgets/:id/edit',
  hasOverriddenOnExit: false,
  factory: $EditBudgetRoute._fromState,
);

mixin $EditBudgetRoute on GoRouteData {
  static EditBudgetRoute _fromState(GoRouterState state) =>
      EditBudgetRoute(id: state.pathParameters['id']!);

  EditBudgetRoute get _self => this as EditBudgetRoute;

  @override
  String get location =>
      GoRouteData.$location('/budgets/${Uri.encodeComponent(_self.id)}/edit');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $goalsRoute => GoRouteData.$route(
  path: '/goals',
  hasOverriddenOnExit: false,
  factory: $GoalsRoute._fromState,
);

mixin $GoalsRoute on GoRouteData {
  static GoalsRoute _fromState(GoRouterState state) => const GoalsRoute();

  @override
  String get location => GoRouteData.$location('/goals');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $addGoalRoute => GoRouteData.$route(
  path: '/goals/new',
  hasOverriddenOnExit: false,
  factory: $AddGoalRoute._fromState,
);

mixin $AddGoalRoute on GoRouteData {
  static AddGoalRoute _fromState(GoRouterState state) => const AddGoalRoute();

  @override
  String get location => GoRouteData.$location('/goals/new');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $goalDetailsRoute => GoRouteData.$route(
  path: '/goals/:id',
  hasOverriddenOnExit: false,
  factory: $GoalDetailsRoute._fromState,
);

mixin $GoalDetailsRoute on GoRouteData {
  static GoalDetailsRoute _fromState(GoRouterState state) =>
      GoalDetailsRoute(id: state.pathParameters['id']!);

  GoalDetailsRoute get _self => this as GoalDetailsRoute;

  @override
  String get location =>
      GoRouteData.$location('/goals/${Uri.encodeComponent(_self.id)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $editGoalRoute => GoRouteData.$route(
  path: '/goals/:id/edit',
  hasOverriddenOnExit: false,
  factory: $EditGoalRoute._fromState,
);

mixin $EditGoalRoute on GoRouteData {
  static EditGoalRoute _fromState(GoRouterState state) =>
      EditGoalRoute(id: state.pathParameters['id']!);

  EditGoalRoute get _self => this as EditGoalRoute;

  @override
  String get location =>
      GoRouteData.$location('/goals/${Uri.encodeComponent(_self.id)}/edit');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $addContributionRoute => GoRouteData.$route(
  path: '/goals/:id/add-money',
  hasOverriddenOnExit: false,
  factory: $AddContributionRoute._fromState,
);

mixin $AddContributionRoute on GoRouteData {
  static AddContributionRoute _fromState(GoRouterState state) =>
      AddContributionRoute(id: state.pathParameters['id']!);

  AddContributionRoute get _self => this as AddContributionRoute;

  @override
  String get location => GoRouteData.$location(
    '/goals/${Uri.encodeComponent(_self.id)}/add-money',
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $debtsRoute => GoRouteData.$route(
  path: '/debts',
  hasOverriddenOnExit: false,
  factory: $DebtsRoute._fromState,
);

mixin $DebtsRoute on GoRouteData {
  static DebtsRoute _fromState(GoRouterState state) => const DebtsRoute();

  @override
  String get location => GoRouteData.$location('/debts');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $addDebtRoute => GoRouteData.$route(
  path: '/debts/new',
  hasOverriddenOnExit: false,
  factory: $AddDebtRoute._fromState,
);

mixin $AddDebtRoute on GoRouteData {
  static AddDebtRoute _fromState(GoRouterState state) => const AddDebtRoute();

  @override
  String get location => GoRouteData.$location('/debts/new');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $debtDetailsRoute => GoRouteData.$route(
  path: '/debts/:id',
  hasOverriddenOnExit: false,
  factory: $DebtDetailsRoute._fromState,
);

mixin $DebtDetailsRoute on GoRouteData {
  static DebtDetailsRoute _fromState(GoRouterState state) =>
      DebtDetailsRoute(id: state.pathParameters['id']!);

  DebtDetailsRoute get _self => this as DebtDetailsRoute;

  @override
  String get location =>
      GoRouteData.$location('/debts/${Uri.encodeComponent(_self.id)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $editDebtRoute => GoRouteData.$route(
  path: '/debts/:id/edit',
  hasOverriddenOnExit: false,
  factory: $EditDebtRoute._fromState,
);

mixin $EditDebtRoute on GoRouteData {
  static EditDebtRoute _fromState(GoRouterState state) =>
      EditDebtRoute(id: state.pathParameters['id']!);

  EditDebtRoute get _self => this as EditDebtRoute;

  @override
  String get location =>
      GoRouteData.$location('/debts/${Uri.encodeComponent(_self.id)}/edit');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $addDebtPaymentRoute => GoRouteData.$route(
  path: '/debts/:id/pay',
  hasOverriddenOnExit: false,
  factory: $AddDebtPaymentRoute._fromState,
);

mixin $AddDebtPaymentRoute on GoRouteData {
  static AddDebtPaymentRoute _fromState(GoRouterState state) =>
      AddDebtPaymentRoute(id: state.pathParameters['id']!);

  AddDebtPaymentRoute get _self => this as AddDebtPaymentRoute;

  @override
  String get location =>
      GoRouteData.$location('/debts/${Uri.encodeComponent(_self.id)}/pay');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $familyRoute => GoRouteData.$route(
  path: '/family',
  hasOverriddenOnExit: false,
  factory: $FamilyRoute._fromState,
);

mixin $FamilyRoute on GoRouteData {
  static FamilyRoute _fromState(GoRouterState state) => const FamilyRoute();

  @override
  String get location => GoRouteData.$location('/family');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $addMemberRoute => GoRouteData.$route(
  path: '/family/new',
  hasOverriddenOnExit: false,
  factory: $AddMemberRoute._fromState,
);

mixin $AddMemberRoute on GoRouteData {
  static AddMemberRoute _fromState(GoRouterState state) =>
      const AddMemberRoute();

  @override
  String get location => GoRouteData.$location('/family/new');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $memberDetailsRoute => GoRouteData.$route(
  path: '/family/:id',
  hasOverriddenOnExit: false,
  factory: $MemberDetailsRoute._fromState,
);

mixin $MemberDetailsRoute on GoRouteData {
  static MemberDetailsRoute _fromState(GoRouterState state) =>
      MemberDetailsRoute(id: state.pathParameters['id']!);

  MemberDetailsRoute get _self => this as MemberDetailsRoute;

  @override
  String get location =>
      GoRouteData.$location('/family/${Uri.encodeComponent(_self.id)}');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $editMemberRoute => GoRouteData.$route(
  path: '/family/:id/edit',
  hasOverriddenOnExit: false,
  factory: $EditMemberRoute._fromState,
);

mixin $EditMemberRoute on GoRouteData {
  static EditMemberRoute _fromState(GoRouterState state) =>
      EditMemberRoute(id: state.pathParameters['id']!);

  EditMemberRoute get _self => this as EditMemberRoute;

  @override
  String get location =>
      GoRouteData.$location('/family/${Uri.encodeComponent(_self.id)}/edit');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $notificationsRoute => GoRouteData.$route(
  path: '/notifications',
  hasOverriddenOnExit: false,
  factory: $NotificationsRoute._fromState,
);

mixin $NotificationsRoute on GoRouteData {
  static NotificationsRoute _fromState(GoRouterState state) =>
      const NotificationsRoute();

  @override
  String get location => GoRouteData.$location('/notifications');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $searchRoute => GoRouteData.$route(
  path: '/search',
  hasOverriddenOnExit: false,
  factory: $SearchRoute._fromState,
);

mixin $SearchRoute on GoRouteData {
  static SearchRoute _fromState(GoRouterState state) => const SearchRoute();

  @override
  String get location => GoRouteData.$location('/search');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $reportsRoute => GoRouteData.$route(
  path: '/reports',
  hasOverriddenOnExit: false,
  factory: $ReportsRoute._fromState,
);

mixin $ReportsRoute on GoRouteData {
  static ReportsRoute _fromState(GoRouterState state) => const ReportsRoute();

  @override
  String get location => GoRouteData.$location('/reports');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $backupRoute => GoRouteData.$route(
  path: '/backup',
  hasOverriddenOnExit: false,
  factory: $BackupRoute._fromState,
);

mixin $BackupRoute on GoRouteData {
  static BackupRoute _fromState(GoRouterState state) => const BackupRoute();

  @override
  String get location => GoRouteData.$location('/backup');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $preferencesRoute => GoRouteData.$route(
  path: '/preferences',
  hasOverriddenOnExit: false,
  factory: $PreferencesRoute._fromState,
);

mixin $PreferencesRoute on GoRouteData {
  static PreferencesRoute _fromState(GoRouterState state) =>
      const PreferencesRoute();

  @override
  String get location => GoRouteData.$location('/preferences');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $aboutRoute => GoRouteData.$route(
  path: '/about',
  hasOverriddenOnExit: false,
  factory: $AboutRoute._fromState,
);

mixin $AboutRoute on GoRouteData {
  static AboutRoute _fromState(GoRouterState state) => const AboutRoute();

  @override
  String get location => GoRouteData.$location('/about');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $appShellRouteData => StatefulShellRouteData.$route(
  factory: $AppShellRouteDataExtension._fromState,
  branches: [
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/',
          hasOverriddenOnExit: false,
          factory: $HomeRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/transactions',
          hasOverriddenOnExit: false,
          factory: $TransactionsRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/schedules',
          hasOverriddenOnExit: false,
          factory: $SchedulesRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/insights',
          hasOverriddenOnExit: false,
          factory: $InsightsRoute._fromState,
        ),
      ],
    ),
    StatefulShellBranchData.$branch(
      routes: [
        GoRouteData.$route(
          path: '/settings',
          hasOverriddenOnExit: false,
          factory: $SettingsRoute._fromState,
        ),
      ],
    ),
  ],
);

extension $AppShellRouteDataExtension on AppShellRouteData {
  static AppShellRouteData _fromState(GoRouterState state) =>
      const AppShellRouteData();
}

mixin $HomeRoute on GoRouteData {
  static HomeRoute _fromState(GoRouterState state) => const HomeRoute();

  @override
  String get location => GoRouteData.$location('/');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $TransactionsRoute on GoRouteData {
  static TransactionsRoute _fromState(GoRouterState state) =>
      const TransactionsRoute();

  @override
  String get location => GoRouteData.$location('/transactions');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $SchedulesRoute on GoRouteData {
  static SchedulesRoute _fromState(GoRouterState state) =>
      const SchedulesRoute();

  @override
  String get location => GoRouteData.$location('/schedules');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $InsightsRoute on GoRouteData {
  static InsightsRoute _fromState(GoRouterState state) => const InsightsRoute();

  @override
  String get location => GoRouteData.$location('/insights');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $SettingsRoute on GoRouteData {
  static SettingsRoute _fromState(GoRouterState state) => const SettingsRoute();

  @override
  String get location => GoRouteData.$location('/settings');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

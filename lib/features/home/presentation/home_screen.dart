import 'package:finanace_tracker/features/debts/presentation/debt_tile.dart';
import 'package:finanace_tracker/core/widgets/glass/glass.dart';
import 'package:finanace_tracker/core/widgets/animations/press_scale.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/responsive/app_insets.dart';
import 'package:finanace_tracker/core/responsive/app_radius.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/home/presentation/bloc/home_cubit.dart';
import 'package:finanace_tracker/features/schedules/presentation/due_payment_tile.dart';
import 'package:finanace_tracker/features/home/presentation/widgets/expense_breakdown.dart';
import 'package:finanace_tracker/features/profile/presentation/profile_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:finanace_tracker/features/transactions/presentation/transaction_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final name = context.watch<ProfileCubit>().state?.name ?? '';

    return AppPage(
      title: 'Hello, $name',
      isTab: true,
      actions: [
        IconButton(
          tooltip: 'Search',
          icon: const Icon(Icons.search_rounded),
          onPressed: () => const SearchRoute().push<void>(context),
        ),
        IconButton(
          tooltip: 'Notifications',
          icon: const Icon(Icons.notifications_outlined),
          onPressed: () => const NotificationsRoute().push<void>(context),
        ),
      ],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => const AddTransactionRoute().push<void>(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add'),
      ),
      body: BlocProvider<HomeCubit>(
        create: (_) => getIt<HomeCubit>(),
        child: LoadView<HomeCubit, HomeData>(
          builder: (_, data) => _Dashboard(data: data),
        ),
      ),
    );
  }
}

class _Dashboard extends StatefulWidget {
  const _Dashboard({required this.data});

  final HomeData data;

  @override
  State<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<_Dashboard> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The day or month may have changed while the app was in the background.
    _lifecycle = AppLifecycleListener(
      onResume: () => context.read<HomeCubit>().refresh(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final month = Formatters.formatMonth(data.today.toDateTime());

    return PageList(
      hasFab: true,
      children: [
        if (data.summaries.isEmpty)
          SummaryCard(label: 'Total balance', value: context.money(0)),
        for (final summary in data.summaries)
          _BalanceCard(summary: summary, month: month),
        const _QuickActions(),
        if (data.incomeToConfirm.isNotEmpty)
          CardGroup(
            title: 'Income to confirm',
            subtitle: 'Tap when the money has arrived',
            children: [
              for (final income in data.incomeToConfirm)
                DuePaymentTile(payment: income, today: data.today),
            ],
          ),
        if (data.recent.isEmpty)
          const EmptyView(
            icon: Icons.receipt_long_outlined,
            title: 'No transactions yet',
            message: 'Tap Add to record your first one.',
          )
        else
          CardGroup(
            title: 'Recent transactions',
            actionText: 'See all',
            onAction: () => const TransactionsRoute().go(context),
            children: [
              for (final entry in data.recent) TransactionTile(entry: entry),
            ],
          ),
        for (final summary in data.summaries)
          if (summary.expenses.isNotEmpty)
            ExpenseBreakdown(
              title: data.summaries.length == 1
                  ? 'Expense breakdown'
                  : 'Expense breakdown (${summary.currencyCode})',
              subtitle: month,
              totals: summary.expenses,
              currencyCode: summary.currencyCode,
            ),
        if (data.debts.isNotEmpty)
          CardGroup(
            title: 'Borrowed money',
            subtitle: 'Still to pay back',
            actionText: 'See all',
            onAction: () => const DebtsRoute().push<void>(context),
            children: [
              for (final debt in data.debts.take(3)) DebtTile(debt: debt),
            ],
          ),
        CardGroup(
          title: 'Upcoming payments',
          subtitle: 'Next ${HomeCubit.daysAhead} days',
          children: [
            if (data.payments.isEmpty)
              const EntryTile(
                icon: Icons.event_available_rounded,
                title: 'Nothing is due',
              ),
            for (final payment in data.payments)
              DuePaymentTile(payment: payment, today: data.today),
          ],
        ),
      ],
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.summary, required this.month});

  final CurrencySummary summary;
  final String month;

  @override
  Widget build(BuildContext context) {
    String money(int amount) =>
        context.money(amount, currencyCode: summary.currencyCode);

    return SummaryCard(
      label: 'Total balance',
      value: money(summary.balanceMinor),
      statsTitle: month,
      stats: [
        ('Income', money(summary.month.incomeMinor)),
        ('Expenses', money(summary.month.expenseMinor)),
        ('Savings', money(summary.month.netMinor)),
      ],
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    Widget action(IconData icon, String label, VoidCallback onTap) => Expanded(
      child: PressScale(
        scale: 0.93,
        child: InkWell(
          borderRadius: AppRadius.borderLg,
          onTap: onTap,
          child: Padding(
            padding: AppInsets.vSm,
            child: Column(
              children: [
                IconAvatar(icon: icon, radius: 22),
                Gap.v8,
                Text(label, style: context.text.labelMedium),
              ],
            ),
          ),
        ),
      ),
    );

    return GlassCard(
      child: Column(
        children: [
          Row(
            children: [
              action(
                Icons.swap_horiz_rounded,
                'Transfer',
                () => const TransferRoute().push<void>(context),
              ),
              action(
                Icons.account_balance_wallet_outlined,
                'Accounts',
                () => const AccountsRoute().push<void>(context),
              ),
              action(
                Icons.pie_chart_outline_rounded,
                'Budgets',
                () => const BudgetsRoute().push<void>(context),
              ),
            ],
          ),
          Row(
            children: [
              action(
                Icons.savings_outlined,
                'Goals',
                () => const GoalsRoute().push<void>(context),
              ),
              action(
                Icons.handshake_outlined,
                'Borrowed',
                () => const DebtsRoute().push<void>(context),
              ),
              action(
                Icons.people_outline_rounded,
                'Family',
                () => const FamilyRoute().push<void>(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

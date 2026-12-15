import 'package:finanace_tracker/features/shared/presentation/date_extension.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/expense_plan.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/presentation/bloc/expense_plans_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EmiOverviewScreen extends StatelessWidget {
  const EmiOverviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'EMIs',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => const AddEmiRoute().push<void>(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('EMI'),
      ),
      body: BlocProvider<ExpensePlansCubit>(
        create: (_) => getIt<ExpensePlansCubit>(param1: true),
        child: LoadView<ExpensePlansCubit, List<ExpensePlan>>(
          builder: (_, plans) => plans.isEmpty
              ? const EmptyView(
                  icon: Icons.account_balance_outlined,
                  title: 'No EMIs yet',
                  message: 'Add a loan to track its installments.',
                )
              : _EmiList(plans: plans),
        ),
      ),
    );
  }
}

class _EmiList extends StatelessWidget {
  const _EmiList({required this.plans});

  final List<ExpensePlan> plans;

  @override
  Widget build(BuildContext context) {
    final running = [
      for (final plan in plans)
        if (plan.schedule.isActive && !plan.isComplete) plan,
    ];
    final ended = [
      for (final plan in plans)
        if (!running.contains(plan)) plan,
    ];

    return PageList(
      hasFab: true,
      children: [
        for (final MapEntry(key: currencyCode, value: plans)
            in running.byCurrency.entries)
          SummaryCard(
            label: 'Due each month',
            value: context.money(
              plans.monthlyTotal,
              currencyCode: currencyCode,
            ),
            stats: [
              (
                'Left to pay',
                context.money(
                  plans.fold(0, (sum, emi) => sum + emi.remainingAmountMinor),
                  currencyCode: currencyCode,
                ),
              ),
              ('Active EMIs', '${plans.length}'),
            ],
          ),
        for (final plan in [...running, ...ended]) _EmiCard(plan: plan),
      ],
    );
  }
}

class _EmiCard extends StatelessWidget {
  const _EmiCard({required this.plan});

  final ExpensePlan plan;

  @override
  Widget build(BuildContext context) {
    final next = plan.upcoming.firstOrNull;
    final nextDate = context.date(next?.scheduledDate.toDateTime());
    final isLate = next?.status == OccurrenceStatus.overdue;

    return ProgressCard(
      icon: Icons.account_balance_outlined,
      title: plan.schedule.name,
      progress: plan.progress,
      isWarning: isLate,
      caption: [
        '${plan.paidInstallments} of ${plan.schedule.totalInstallments} paid',
        if (plan.isComplete)
          'Completed'
        else if (!plan.schedule.isActive)
          'Stopped'
        else if (next != null)
          '${isLate ? 'Overdue since' : 'Next'} $nextDate',
      ].join(' • '),
      onTap: () => EmiDetailsRoute(id: plan.schedule.id).push<void>(context),
    );
  }
}

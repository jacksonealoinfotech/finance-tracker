import 'package:finanace_tracker/features/shared/presentation/date_extension.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/expense_plan.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/presentation/bloc/expense_plans_cubit.dart';
import 'package:finanace_tracker/features/schedules/presentation/schedule_labels.dart';
import 'package:finanace_tracker/features/categories/presentation/category_style.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class RecurringExpensesScreen extends StatelessWidget {
  const RecurringExpensesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Recurring expenses',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => const AddRecurringExpenseRoute().push<void>(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Expense'),
      ),
      body: BlocProvider<ExpensePlansCubit>(
        create: (_) => getIt<ExpensePlansCubit>(param1: false),
        child: LoadView<ExpensePlansCubit, List<ExpensePlan>>(
          builder: (context, plans) {
            if (plans.isEmpty) {
              return const EmptyView(
                icon: Icons.event_repeat_rounded,
                title: 'No recurring expenses yet',
                message: 'Add rent, subscriptions or bills.',
              );
            }
            final active = [
              for (final plan in plans)
                if (plan.schedule.isActive) plan,
            ];
            final stopped = [
              for (final plan in plans)
                if (!plan.schedule.isActive) plan,
            ];

            return PageList(
              hasFab: true,
              children: [
                for (final MapEntry(key: currencyCode, value: plans)
                    in active.byCurrency.entries)
                  SummaryCard(
                    label: 'Average each month',
                    value: context.money(
                      plans.monthlyTotal,
                      currencyCode: currencyCode,
                    ),
                  ),
                if (active.isNotEmpty)
                  CardGroup(
                    children: [for (final plan in active) _Tile(plan: plan)],
                  ),
                if (stopped.isNotEmpty)
                  CardGroup(
                    title: 'Stopped',
                    children: [for (final plan in stopped) _Tile(plan: plan)],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.plan});

  final ExpensePlan plan;

  @override
  Widget build(BuildContext context) {
    final schedule = plan.schedule;
    final next = plan.upcoming.firstOrNull;
    final nextDate = context.date(next?.scheduledDate.toDateTime());
    final isLate = next?.status == OccurrenceStatus.overdue;

    return EntryTile(
      icon: iconForKey(plan.transactionCategory.icon),
      iconColor: categoryColor(plan.transactionCategory.color),
      title: schedule.name,
      subtitle: [
        schedule.repeats,
        if (next != null) '${isLate ? 'Overdue since' : 'Next'} $nextDate',
      ].join(' • '),
      value: context.money(
        schedule.amountMinor,
        currencyCode: plan.account.currencyCode,
      ),
      onTap: () =>
          RecurringExpenseDetailsRoute(id: schedule.id).push<void>(context),
    );
  }
}

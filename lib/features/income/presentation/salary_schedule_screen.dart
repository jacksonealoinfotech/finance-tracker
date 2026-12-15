import 'package:finanace_tracker/features/schedules/presentation/schedule_labels.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:finanace_tracker/core/widgets/buttons/app_button.dart';
import 'package:finanace_tracker/features/income/presentation/bloc/income_plans_cubit.dart';

/// Pay days of every repeating salary.
class SalaryScheduleScreen extends StatelessWidget {
  const SalaryScheduleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Salary schedule',
      body: BlocProvider<IncomePlansCubit>(
        create: (_) => getIt<IncomePlansCubit>(),
        child: LoadView<IncomePlansCubit, List<IncomePlan>>(
          builder: (context, plans) {
            final salaries = plans.where(
              (plan) =>
                  plan.source.type == IncomeSourceType.salary &&
                  plan.schedule != null,
            );
            if (salaries.isEmpty) {
              return SingleChildScrollView(
                child: EmptyView(
                  icon: Icons.event_repeat_rounded,
                  title: 'No salary set up yet',
                  message:
                      'Add the amount and the days it usually arrives. Your '
                      'pay days then appear here every month.',
                  actionText: 'Set up salary',
                  onAction: () =>
                      const AddIncomeSourceRoute(type: IncomeSourceType.salary)
                          .push<void>(context),
                ),
              );
            }
            return PageList(
              children: [
                for (final plan in salaries) ExpectedIncomeSection(plan: plan),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// The next payments of a repeating income, with a button to confirm the first.
class ExpectedIncomeSection extends StatelessWidget {
  const ExpectedIncomeSection({required this.plan, super.key});

  /// Must have a schedule.
  final IncomePlan plan;

  @override
  Widget build(BuildContext context) {
    final schedule = plan.schedule!;
    final next = plan.upcoming.firstOrNull;
    String money(int amount) =>
        context.money(amount, currencyCode: plan.account?.currencyCode);
    void confirm(String id) =>
        PaymentConfirmationRoute(id: id).push<void>(context);

    return Column(
      spacing: 16,
      children: [
        SummaryCard(
          label: schedule.name,
          value: money(schedule.amountMinor),
          stats: [
            ('Repeats', schedule.repeats),
            ('Paid to', plan.account?.name ?? ''),
          ],
        ),
        if (next != null) ...[
          AppButton(
            text: 'Confirm income received',
            isFullWidth: true,
            icon: const Icon(Icons.check_rounded),
            onPressed: () => confirm(next.id),
          ),
          CardGroup(
            title: 'Expected next',
            children: [
              for (final occurrence in plan.upcoming)
                EntryTile(
                  icon: Icons.event_outlined,
                  title: schedule.expectedDates(context, occurrence),
                  subtitle: occurrence.status == OccurrenceStatus.overdue
                      ? 'Overdue'
                      : null,
                  value: money(occurrence.expectedAmountMinor),
                  onTap: () => confirm(occurrence.id),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

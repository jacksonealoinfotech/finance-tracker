import 'package:finanace_tracker/features/shared/presentation/date_extension.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/widgets/display/common_components.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/goals/domain/entities/savings_goal.dart';
import 'package:finanace_tracker/features/goals/presentation/bloc/goals_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Savings goals',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => const AddGoalRoute().push<void>(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Goal'),
      ),
      body: BlocProvider<GoalsCubit>(
        create: (_) => getIt<GoalsCubit>(),
        child: LoadView<GoalsCubit, List<SavingsGoal>>(
          builder: (context, goals) {
            if (goals.isEmpty) {
              return const SingleChildScrollView(
                child: EmptyView(
                  icon: Icons.savings_outlined,
                  title: 'No savings goals yet',
                  message: 'Start with something you want to save for.',
                ),
              );
            }
            List<SavingsGoal> withStatus(SavingsGoalStatus status) => [
              for (final goal in goals)
                if (goal.status == status) goal,
            ];
            final active = withStatus(SavingsGoalStatus.active);
            final completed = withStatus(SavingsGoalStatus.completed);
            final cancelled = withStatus(SavingsGoalStatus.cancelled);
            int total(int Function(SavingsGoal goal) amountOf) =>
                active.fold(0, (sum, goal) => sum + amountOf(goal));

            return PageList(
              hasFab: true,
              children: [
                if (active.isNotEmpty)
                  SummaryCard(
                    label: 'Saved so far',
                    value: context.money(
                      total((goal) => goal.currentAmountMinor),
                    ),
                    stats: [
                      (
                        'Target',
                        context.money(total((goal) => goal.targetAmountMinor)),
                      ),
                      (
                        'To go',
                        context.money(total((goal) => goal.remainingMinor)),
                      ),
                    ],
                  ),
                for (final goal in active) _GoalCard(goal: goal),
                if (completed.isNotEmpty)
                  const SectionHeader(title: 'Completed'),
                for (final goal in completed) _GoalCard(goal: goal),
                if (cancelled.isNotEmpty)
                  const SectionHeader(title: 'Cancelled'),
                for (final goal in cancelled) _GoalCard(goal: goal),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal});

  final SavingsGoal goal;

  @override
  Widget build(BuildContext context) {
    final isActive = goal.status == SavingsGoalStatus.active;
    final isOverdue = isActive && goal.isOverdue(CalendarDate.today());
    final date = context.date(goal.targetDate?.toDateTime());
    final status = !isActive
        ? null
        : goal.isReached
        ? 'Target reached'
        : isOverdue
        ? 'Was due $date'
        : goal.targetDate == null
        ? null
        : 'By $date';

    final amounts =
        '${context.money(goal.currentAmountMinor)} of '
        '${context.money(goal.targetAmountMinor)}';

    return ProgressCard(
      icon: Icons.savings_outlined,
      title: goal.name,
      progress: goal.progress,
      isWarning: isOverdue,
      caption: [amounts, ?status].join('\n'),
      onTap: () => GoalDetailsRoute(id: goal.id).push<void>(context),
    );
  }
}

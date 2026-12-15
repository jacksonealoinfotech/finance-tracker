import 'package:finanace_tracker/features/shared/presentation/date_extension.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/router/navigation_extensions.dart';
import 'package:finanace_tracker/core/widgets/buttons/app_button.dart';
import 'package:finanace_tracker/core/widgets/feedback/app_dialogs.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/goals/domain/entities/savings_goal.dart';
import 'package:finanace_tracker/features/goals/presentation/bloc/goal_details_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Progress of one goal and the money that was added to it.
class GoalDetailsScreen extends StatelessWidget {
  const GoalDetailsScreen({required this.goalId, super.key});

  final String goalId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<GoalDetailsCubit>(
      create: (_) => getIt<GoalDetailsCubit>(param1: goalId),
      child: Builder(
        builder: (context) {
          final details = context.watch<GoalDetailsCubit>().state?.getOrNull();

          return AppPage(
            title: 'Goal details',
            actions: [
              if (details != null) ...[
                if (details.goal.status == SavingsGoalStatus.active)
                  IconButton(
                    tooltip: 'Edit',
                    icon: const Icon(Icons.edit_outlined),
                    onPressed: () =>
                        EditGoalRoute(id: goalId).push<void>(context),
                  ),
                _Menu(details: details),
              ],
            ],
            body: LoadView<GoalDetailsCubit, GoalDetails>(
              builder: (_, details) => _Details(details: details),
            ),
          );
        },
      ),
    );
  }
}

Future<void> _setStatus(
  BuildContext context,
  SavingsGoalStatus status,
  String message,
) async {
  switch (await context.read<GoalDetailsCubit>().setStatus(status)) {
    case Success():
      MessengerService.showSuccess(message);
    case FailureResult(:final failure):
      MessengerService.showError(failure.message);
  }
}

/// Cancel or reopen, and delete if no money was added.
class _Menu extends StatelessWidget {
  const _Menu({required this.details});

  final GoalDetails details;

  Future<void> _cancel(BuildContext context) async {
    final confirmed = await AppDialogs.showConfirmDialog(
      context: context,
      title: 'Cancel ${details.goal.name}?',
      message: 'Its history stays, and you can reopen it later.',
      confirmText: 'Cancel goal',
      cancelText: 'Keep',
    );
    if (!confirmed || !context.mounted) return;
    await _setStatus(context, SavingsGoalStatus.cancelled, 'Goal cancelled');
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await AppDialogs.showConfirmDialog(
      context: context,
      title: 'Delete ${details.goal.name}?',
      message: 'This cannot be undone.',
      confirmText: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    switch (await context.read<GoalDetailsCubit>().delete()) {
      case Success():
        if (context.mounted) context.popOrFallback();
        MessengerService.showSuccess('Goal deleted');
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isActive = details.goal.status == SavingsGoalStatus.active;

    return PopupMenuButton<VoidCallback>(
      tooltip: 'More',
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        if (isActive)
          PopupMenuItem(
            value: () => _cancel(context),
            child: const Text('Cancel goal'),
          )
        else
          PopupMenuItem(
            value: () =>
                _setStatus(context, SavingsGoalStatus.active, 'Goal reopened'),
            child: const Text('Reopen goal'),
          ),
        if (details.contributions.isEmpty)
          PopupMenuItem(
            value: () => _delete(context),
            child: const Text('Delete goal'),
          ),
      ],
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.details});

  final GoalDetails details;

  @override
  Widget build(BuildContext context) {
    final (:today, :goal, :contributions) = details;
    final isActive = goal.status == SavingsGoalStatus.active;
    final isOverdue = isActive && goal.isOverdue(today);

    return PageList(
      children: [
        SummaryCard(
          label: '${goal.name}: saved so far',
          value: context.money(goal.currentAmountMinor),
        ),
        ProgressCard(
          icon: Icons.savings_outlined,
          title: 'Progress',
          progress: goal.progress,
          isWarning: isOverdue,
          caption: goal.isReached
              ? 'Target reached'
              : '${context.money(goal.remainingMinor)} to go',
        ),
        DetailCard(
          rows: [
            if (!isActive)
              (
                'Status',
                goal.status == SavingsGoalStatus.completed
                    ? 'Completed'
                    : 'Cancelled',
              ),
            ('Target', context.money(goal.targetAmountMinor)),
            if (goal.targetDate case final date?)
              (
                'Target date',
                '${context.date(date.toDateTime())}'
                    '${isOverdue ? ' (passed)' : ''}',
              ),
            if (isActive)
              if (goal.monthlyAmountNeeded(today) case final amount?)
                ('Save each month', context.money(amount)),
            if (goal.description case final note?) ('Note', note),
          ],
        ),
        if (isActive && goal.isReached)
          AppButton(
            text: 'Mark as completed',
            isFullWidth: true,
            onPressed: () => _setStatus(
              context,
              SavingsGoalStatus.completed,
              'Goal completed',
            ),
          ),
        if (isActive)
          AppButton(
            text: 'Add money',
            variant: goal.isReached
                ? ButtonVariant.outlined
                : ButtonVariant.primary,
            isFullWidth: true,
            onPressed: () =>
                AddContributionRoute(id: goal.id).push<void>(context),
          ),
        if (contributions.isNotEmpty)
          CardGroup(
            title: 'Money added',
            children: [
              for (final contribution in contributions)
                _ContributionTile(
                  contribution: contribution,
                  canRemove: isActive,
                ),
            ],
          ),
      ],
    );
  }
}

class _ContributionTile extends StatelessWidget {
  const _ContributionTile({
    required this.contribution,
    required this.canRemove,
  });

  final SavingsContribution contribution;
  final bool canRemove;

  Future<void> _remove(BuildContext context, String amount) async {
    final cubit = context.read<GoalDetailsCubit>();
    final confirmed = await AppDialogs.showConfirmDialog(
      context: context,
      title: 'Remove $amount?',
      message: 'It no longer counts towards this goal.',
      confirmText: 'Remove',
      isDestructive: true,
    );
    if (!confirmed) return;

    switch (await cubit.removeMoney(contribution.id)) {
      case Success():
        MessengerService.showSuccess('Money removed');
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount = context.money(contribution.amountMinor);

    return ListTile(
      title: Text(amount),
      subtitle: Text(
        [
          context.date(contribution.date.toDateTime()),
          ?contribution.notes,
        ].join(' • '),
      ),
      trailing: canRemove
          ? IconButton(
              tooltip: 'Remove',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () => _remove(context, amount),
            )
          : null,
    );
  }
}

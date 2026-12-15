import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/router/navigation_extensions.dart';
import 'package:finanace_tracker/core/widgets/buttons/app_button.dart';
import 'package:finanace_tracker/core/widgets/feedback/app_dialogs.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/expense_plan.dart';
import 'package:finanace_tracker/features/schedules/presentation/bloc/expense_plan_cubit.dart';
import 'package:finanace_tracker/features/schedules/presentation/occurrence_tile.dart';
import 'package:finanace_tracker/features/schedules/presentation/schedule_labels.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Progress, next payments and settings of one EMI or recurring expense.
class ExpensePlanScreen extends StatelessWidget {
  const ExpensePlanScreen({
    required this.scheduleId,
    required this.isEmi,
    super.key,
  });

  final String scheduleId;
  final bool isEmi;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ExpensePlanCubit>(
      create: (_) => getIt<ExpensePlanCubit>(param1: scheduleId),
      child: Builder(
        builder: (context) {
          final plan = context.watch<ExpensePlanCubit>().state?.getOrNull();

          return AppPage(
            title: isEmi ? 'EMI details' : 'Recurring expense',
            actions: [
              if (plan != null) ...[
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () => isEmi
                      ? EditEmiRoute(id: scheduleId).push<void>(context)
                      : EditRecurringExpenseRoute(id: scheduleId)
                            .push<void>(context),
                ),
                _Menu(plan: plan),
              ],
            ],
            body: LoadView<ExpensePlanCubit, ExpensePlan>(
              builder: (_, plan) => _Details(plan: plan),
            ),
          );
        },
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.plan});

  final ExpensePlan plan;

  Future<void> _restart(BuildContext context) async {
    final cubit = context.read<ExpensePlanCubit>();
    final confirmed = await AppDialogs.showConfirmDialog(
      context: context,
      title: 'Start ${plan.schedule.name} again?',
      message:
          'Payments that were due in the meantime appear as overdue. You can '
          'confirm or skip them.',
      confirmText: 'Start again',
    );
    if (!confirmed) return;
    if (await cubit.setActive(isActive: true) case FailureResult(
      :final failure,
    )) {
      MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final schedule = plan.schedule;
    final next = plan.upcoming.firstOrNull;
    final total = schedule.totalInstallments;
    final name = schedule.isActive
        ? schedule.name
        : '${schedule.name} (stopped)';
    String money(int amount) =>
        context.money(amount, currencyCode: plan.account.currencyCode);

    return PageList(
      children: [
        if (total == null)
          SummaryCard(
            label: name,
            value: money(schedule.amountMinor),
            stats: [
              ('Repeats', schedule.repeats),
              ('Paid from', plan.account.name),
            ],
          )
        else ...[
          SummaryCard(
            label: '$name: left to pay',
            value: money(plan.remainingAmountMinor),
            stats: [
              ('Installment', money(schedule.amountMinor)),
              ('Left', '${plan.remainingInstallments} of $total'),
            ],
          ),
          ProgressCard(
            icon: Icons.flag_outlined,
            title: plan.isComplete ? 'Completed' : 'Progress',
            progress: plan.progress,
            caption: [
              '${plan.paidInstallments} of $total installments paid',
              if (plan.skippedCount > 0) '${plan.skippedCount} skipped',
            ].join(' • '),
          ),
        ],
        if (next != null)
          AppButton(
            text: 'Confirm next payment',
            isFullWidth: true,
            icon: const Icon(Icons.check_rounded),
            onPressed: () =>
                PaymentConfirmationRoute(id: next.id).push<void>(context),
          ),
        if (!schedule.isActive && !plan.isComplete)
          AppButton(
            text: 'Start again',
            variant: ButtonVariant.outlined,
            isFullWidth: true,
            onPressed: () => _restart(context),
          ),
        if (next != null)
          CardGroup(
            title: 'Next payments',
            children: [
              for (final occurrence in plan.upcoming)
                OccurrenceTile(occurrence: occurrence, plan: plan),
            ],
          ),
        CardGroup(
          children: [
            EntryTile(
              icon: Icons.history_rounded,
              title: 'All payments',
              subtitle: 'Paid, skipped and still to pay',
              onTap: () =>
                  ScheduleHistoryRoute(id: schedule.id).push<void>(context),
            ),
          ],
        ),
        DetailCard(
          rows: [
            if (schedule.lenderName case final lender?) ('Lender', lender),
            ('Paid from', plan.account.name),
            ('Category', plan.transactionCategory.name),
            ('Repeats', schedule.repeats),
            (
              'Reminder',
              reminderLabel(
                schedule.reminderEnabled ? schedule.reminderDaysBefore : null,
              ),
            ),
            if (schedule.notes case final notes?) ('Note', notes),
          ],
        ),
      ],
    );
  }
}

/// Stop, and delete if no payment was recorded.
class _Menu extends StatelessWidget {
  const _Menu({required this.plan});

  final ExpensePlan plan;

  Future<void> _stop(BuildContext context) async {
    final cubit = context.read<ExpensePlanCubit>();
    final confirmed = await AppDialogs.showConfirmDialog(
      context: context,
      title: 'Stop ${plan.schedule.name}?',
      message:
          'Future payments are removed. Payments that you recorded stay, and '
          'you can start it again.',
      confirmText: 'Stop',
    );
    if (!confirmed) return;
    switch (await cubit.setActive(isActive: false)) {
      case Success():
        MessengerService.showSuccess('${plan.schedule.name} stopped');
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await AppDialogs.showConfirmDialog(
      context: context,
      title: 'Delete ${plan.schedule.name}?',
      message: 'This cannot be undone.',
      confirmText: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    switch (await context.read<ExpensePlanCubit>().delete()) {
      case Success():
        if (context.mounted) context.popOrFallback();
        MessengerService.showSuccess('${plan.schedule.name} deleted');
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canStop = plan.schedule.isActive && !plan.isComplete;
    final canDelete = plan.paidCount == 0;
    if (!canStop && !canDelete) return const SizedBox.shrink();

    return PopupMenuButton<VoidCallback>(
      tooltip: 'More',
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        if (canStop)
          PopupMenuItem(value: () => _stop(context), child: const Text('Stop')),
        if (canDelete)
          PopupMenuItem(
            value: () => _delete(context),
            child: const Text('Delete'),
          ),
      ],
    );
  }
}

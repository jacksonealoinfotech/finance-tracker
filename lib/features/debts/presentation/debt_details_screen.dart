import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/router/navigation_extensions.dart';
import 'package:finanace_tracker/core/widgets/buttons/app_button.dart';
import 'package:finanace_tracker/core/widgets/feedback/app_dialogs.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/debts/domain/entities/debt.dart';
import 'package:finanace_tracker/features/debts/presentation/bloc/debt_details_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/date_extension.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// What is paid and pending of one debt, with every payment.
class DebtDetailsScreen extends StatelessWidget {
  const DebtDetailsScreen({required this.debtId, super.key});

  final String debtId;

  Future<void> _delete(BuildContext context, Debt debt) async {
    final confirmed = await AppDialogs.showConfirmDialog(
      context: context,
      title: 'Delete the debt to ${debt.lenderName}?',
      message:
          'Its payments are deleted too, and the balances of your accounts '
          'are updated. This cannot be undone.',
      confirmText: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    switch (await context.read<DebtDetailsCubit>().delete()) {
      case Success():
        if (context.mounted) context.popOrFallback();
        MessengerService.showSuccess('Debt deleted');
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<DebtDetailsCubit>(
      create: (_) => getIt<DebtDetailsCubit>(param1: debtId),
      child: Builder(
        builder: (context) {
          final debt = context
              .watch<DebtDetailsCubit>()
              .state
              ?.getOrNull()
              ?.debt;

          return AppPage(
            title: 'Debt details',
            actions: [
              if (debt != null) ...[
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () =>
                      EditDebtRoute(id: debtId).push<void>(context),
                ),
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => _delete(context, debt),
                ),
              ],
            ],
            body: LoadView<DebtDetailsCubit, DebtDetails>(
              builder: (_, details) => _Details(details: details),
            ),
          );
        },
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.details});

  final DebtDetails details;

  @override
  Widget build(BuildContext context) {
    final (:today, :debt, :payments, accounts: _) = details;
    final isOverdue = debt.isOverdue(today);
    String money(int amount) =>
        context.money(amount, currencyCode: debt.currencyCode);

    return PageList(
      children: [
        SummaryCard(
          label: '${debt.lenderName}: left to pay',
          value: money(debt.remainingMinor),
          stats: [
            ('Borrowed', money(debt.amountMinor)),
            ('Paid', money(debt.paidMinor)),
          ],
        ),
        ProgressCard(
          icon: Icons.handshake_outlined,
          title: 'Progress',
          progress: debt.progress,
          isWarning: isOverdue,
          caption: debt.isPaid
              ? 'Everything is paid back'
              : '${money(debt.remainingMinor)} pending',
        ),
        if (!debt.isPaid)
          AppButton(
            text: 'Add payment',
            isFullWidth: true,
            icon: const Icon(Icons.add_rounded),
            onPressed: () =>
                AddDebtPaymentRoute(id: debt.id).push<void>(context),
          ),
        DetailCard(
          rows: [
            ('Borrowed from', debt.lenderName),
            if (debt.memberName case final name?) ('Borrowed by', name),
            ('Borrowed on', context.date(debt.borrowedOn.toDateTime())),
            if (debt.dueDate case final date?)
              (
                'Due date',
                '${context.date(date.toDateTime())}'
                    '${isOverdue ? ' (passed)' : ''}',
              ),
            if (debt.notes case final note?) ('Note', note),
          ],
        ),
        if (payments.isNotEmpty)
          CardGroup(
            title: 'Payments',
            children: [
              for (final payment in payments)
                _PaymentTile(payment: payment, currencyCode: debt.currencyCode),
            ],
          ),
      ],
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({required this.payment, required this.currencyCode});

  final DebtPayment payment;
  final String currencyCode;

  Future<void> _remove(BuildContext context, String amount) async {
    final cubit = context.read<DebtDetailsCubit>();
    final account = payment.accountName;
    final confirmed = await AppDialogs.showConfirmDialog(
      context: context,
      title: 'Remove $amount?',
      message: account == null
          ? 'This amount becomes pending again.'
          : 'This amount becomes pending again, and goes back to $account.',
      confirmText: 'Remove',
      isDestructive: true,
    );
    if (!confirmed) return;

    switch (await cubit.removePayment(payment.id)) {
      case Success():
        MessengerService.showSuccess('Payment removed');
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount = context.money(
      payment.amountMinor,
      currencyCode: currencyCode,
    );

    return ListTile(
      title: Text(amount),
      subtitle: Text(
        [
          context.date(payment.date.toDateTime()),
          ?payment.accountName,
          ?payment.notes,
        ].join(' • '),
      ),
      trailing: IconButton(
        tooltip: 'Remove',
        icon: const Icon(Icons.delete_outline_rounded),
        onPressed: () => _remove(context, amount),
      ),
    );
  }
}

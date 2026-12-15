import 'package:finanace_tracker/features/shared/presentation/date_extension.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/router/navigation_extensions.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/widgets/buttons/app_button.dart';
import 'package:finanace_tracker/core/widgets/feedback/app_dialogs.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/accounts/presentation/account_labels.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/presentation/bloc/transaction_details_cubit.dart';
import 'package:finanace_tracker/features/transactions/presentation/transaction_labels.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TransactionDetailsScreen extends StatelessWidget {
  const TransactionDetailsScreen({required this.transactionId, super.key});

  final String transactionId;

  Future<void> _delete(BuildContext context, TransactionEntry entry) async {
    final transaction = entry.transaction;
    final confirmed = await AppDialogs.showConfirmDialog(
      context: context,
      title: 'Delete ${transaction.description}?',
      message: transaction.scheduleOccurrenceId != null
          ? 'The scheduled payment becomes pending again.'
          : transaction.type == TransactionType.transfer
          ? 'The money goes back from ${entry.toAccountName} to '
                '${entry.accountName}.'
          : transaction.type == TransactionType.debt
          ? transaction.signedAmountMinor < 0
                ? 'This amount becomes pending again, and goes back to '
                      '${entry.accountName}.'
                : 'Your account balance will be updated. The borrowed money '
                      'itself stays on its page.'
          : 'Your account balance will be updated.',
      confirmText: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    final result = await context.read<TransactionDetailsCubit>().delete();
    switch (result) {
      case Success():
        if (context.mounted) context.popOrFallback();
        MessengerService.showSuccess('Transaction deleted');
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TransactionDetailsCubit>(
      create: (_) => getIt<TransactionDetailsCubit>(param1: transactionId),
      child: Builder(builder: _buildPage),
    );
  }

  Widget _buildPage(BuildContext context) {
    final type = context
        .watch<TransactionDetailsCubit>()
        .state
        ?.getOrNull()
        ?.entry
        .transaction
        .type;

    return AppPage(
      title: 'Transaction details',
      actions: [
        // Borrowed money is edited on its own page.
        if (type != null && type != TransactionType.debt)
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () =>
                EditTransactionRoute(id: transactionId).push<void>(context),
          ),
      ],
      body: LoadView<TransactionDetailsCubit, TransactionDetails>(
        builder: (context, details) {
          final (:entry, :transferAccounts) = details;
          final transaction = entry.transaction;
          final isTransfer = transaction.type == TransactionType.transfer;
          return PageList(
            children: [
              SummaryCard(
                label: transaction.description,
                value: context.money(
                  transaction.amountMinor,
                  currencyCode: entry.currencyCode,
                ),
              ),
              DetailCard(
                rows: [
                  ('Type', transaction.type.label),
                  if (entry.categoryName case final name?) ('Category', name),
                  if (entry.incomeSourceName case final name?)
                    ('Income source', name),
                  if (entry.memberName case final name?)
                    ('Family member', name),
                  if (entry.toAccountName case final to?) ...[
                    ('From account', entry.accountName),
                    ('To account', to),
                  ] else
                    ('Account', entry.accountName),
                  ('Date', context.date(transaction.date.toDateTime())),
                  if (transaction.scheduleOccurrenceId != null)
                    ('Source', 'Scheduled payment'),
                  if (transaction.notes case final note?) ('Note', note),
                  ('Added', context.dateTime(transaction.createdAt.toLocal())),
                ],
              ),
              if (transferAccounts.isNotEmpty)
                CardGroup(
                  title: 'Balances now',
                  children: [
                    for (final (:account, :balanceMinor) in transferAccounts)
                      EntryTile(
                        icon: account.type.icon,
                        title: account.name,
                        value: context.money(
                          balanceMinor,
                          currencyCode: account.currencyCode,
                        ),
                        valueColor: balanceMinor < 0
                            ? context.colors.error
                            : null,
                        onTap: () =>
                            AccountDetailsRoute(id: account.id)
                                .push<void>(context),
                      ),
                  ],
                ),
              if (transaction.debtId case final debtId?)
                CardGroup(
                  children: [
                    EntryTile(
                      icon: Icons.handshake_outlined,
                      title: 'Borrowed money',
                      subtitle: 'See what is paid and pending',
                      onTap: () =>
                          DebtDetailsRoute(id: debtId).push<void>(context),
                    ),
                  ],
                ),
              AppButton(
                text: isTransfer ? 'Delete transfer' : 'Delete transaction',
                variant: ButtonVariant.outlined,
                isFullWidth: true,
                icon: const Icon(Icons.delete_outline_rounded),
                onPressed: () => _delete(context, entry),
              ),
            ],
          );
        },
      ),
    );
  }
}

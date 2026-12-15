import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/router/navigation_extensions.dart';
import 'package:finanace_tracker/core/widgets/buttons/app_button.dart';
import 'package:finanace_tracker/core/widgets/feedback/app_dialogs.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/presentation/account_labels.dart';
import 'package:finanace_tracker/features/accounts/presentation/bloc/account_details_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/presentation/bloc/transaction_list_cubit.dart';
import 'package:finanace_tracker/features/transactions/presentation/transaction_history.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Balance, how it is made up, and the history of one account.
class AccountDetailsScreen extends StatelessWidget {
  const AccountDetailsScreen({required this.accountId, super.key});

  final String accountId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AccountDetailsCubit>(
          create: (_) => getIt<AccountDetailsCubit>(param1: accountId),
        ),
        BlocProvider<TransactionListCubit>(
          create: (_) =>
              getIt<TransactionListCubit>()
                ..setFilter(TransactionFilter(accountId: accountId)),
        ),
      ],
      child: Builder(
        builder: (context) {
          final summary = context
              .watch<AccountDetailsCubit>()
              .state
              ?.getOrNull();

          return AppPage(
            title: 'Account details',
            actions: [
              if (summary != null) ...[
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () =>
                      EditAccountRoute(id: accountId).push<void>(context),
                ),
                _Menu(summary: summary),
              ],
            ],
            body: LoadView<AccountDetailsCubit, AccountSummary>(
              builder: (_, summary) =>
                  LoadView<TransactionListCubit, TransactionList>(
                    builder: (_, list) => TransactionHistory(
                      entries: list.entries,
                      accountId: accountId,
                      header: [
                        _Balance(summary: summary),
                        if (list.entries.isEmpty)
                          const EmptyView(
                            icon: Icons.receipt_long_outlined,
                            title: 'No transactions yet',
                            message: 'This account has not been used.',
                          ),
                      ],
                    ),
                  ),
            ),
          );
        },
      ),
    );
  }
}

/// Hide or show, and delete if nothing uses the account.
class _Menu extends StatelessWidget {
  const _Menu({required this.summary});

  final AccountSummary summary;

  Future<void> _setHidden(
    BuildContext context, {
    required bool isHidden,
  }) async {
    final cubit = context.read<AccountDetailsCubit>();
    if (isHidden) {
      final confirmed = await AppDialogs.showConfirmDialog(
        context: context,
        title: 'Hide ${summary.account.name}?',
        message:
            'It leaves your total balance and can no longer be chosen. Its '
            'transactions stay, and you can show it again.',
        confirmText: 'Hide',
      );
      if (!confirmed) return;
    }
    switch (await cubit.setHidden(isHidden: isHidden)) {
      case Success():
        MessengerService.showSuccess(
          isHidden ? 'Account hidden' : 'Account shown again',
        );
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await AppDialogs.showConfirmDialog(
      context: context,
      title: 'Delete ${summary.account.name}?',
      message: 'This cannot be undone.',
      confirmText: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    switch (await context.read<AccountDetailsCubit>().delete()) {
      case Success():
        if (context.mounted) context.popOrFallback();
        MessengerService.showSuccess('Account deleted');
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isActive = summary.account.isActive;

    return PopupMenuButton<VoidCallback>(
      tooltip: 'More',
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: () => _setHidden(context, isHidden: isActive),
          child: Text(isActive ? 'Hide account' : 'Show account'),
        ),
        if (!summary.isInUse)
          PopupMenuItem(
            value: () => _delete(context),
            child: const Text('Delete account'),
          ),
      ],
    );
  }
}

class _Balance extends StatelessWidget {
  const _Balance({required this.summary});

  final AccountSummary summary;

  @override
  Widget build(BuildContext context) {
    final account = summary.account;
    String money(int amount) =>
        context.money(amount, currencyCode: account.currencyCode);

    return Column(
      spacing: 16,
      children: [
        SummaryCard(
          label: account.isActive ? account.name : '${account.name} (hidden)',
          value: money(summary.balanceMinor),
        ),
        DetailCard(
          rows: [
            ('Type', account.type.label),
            if (account.institutionName case final bank?) ('Bank', bank),
            if (account.lastFourDigits case final digits?)
              ('Number', '•••• $digits'),
            ('Opening balance', money(account.openingBalanceMinor)),
            ('Income', '+${money(summary.incomeMinor)}'),
            ('Spending', '-${money(summary.expenseMinor)}'),
            ('Transfers in', '+${money(summary.transferInMinor)}'),
            ('Transfers out', '-${money(summary.transferOutMinor)}'),
            if (summary.borrowedMinor > 0)
              ('Borrowed', '+${money(summary.borrowedMinor)}'),
            if (summary.repaidMinor > 0)
              ('Paid back', '-${money(summary.repaidMinor)}'),
          ],
        ),
        if (account.isActive)
          AppButton(
            text: 'Transfer money',
            variant: ButtonVariant.outlined,
            isFullWidth: true,
            icon: const Icon(Icons.swap_horiz_rounded),
            onPressed: () =>
                TransferRoute(fromAccountId: account.id).push<void>(context),
          ),
      ],
    );
  }
}

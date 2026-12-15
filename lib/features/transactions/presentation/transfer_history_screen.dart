import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/filter_chips.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/presentation/bloc/transaction_list_cubit.dart';
import 'package:finanace_tracker/features/transactions/presentation/bloc/transfer_overview_cubit.dart';
import 'package:finanace_tracker/features/transactions/presentation/transaction_history.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Every transfer, for all accounts or one of them.
class TransferHistoryScreen extends StatelessWidget {
  const TransferHistoryScreen({super.key});

  static TransactionFilter _filter([String? accountId]) =>
      TransactionFilter(type: TransactionType.transfer, accountId: accountId);

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Transfers',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => const TransferRoute().push<void>(context),
        icon: const Icon(Icons.swap_horiz_rounded),
        label: const Text('Transfer'),
      ),
      body: MultiBlocProvider(
        providers: [
          BlocProvider<TransferOverviewCubit>(
            create: (_) => getIt<TransferOverviewCubit>(),
          ),
          BlocProvider<TransactionListCubit>(
            create: (_) => getIt<TransactionListCubit>()..setFilter(_filter()),
          ),
        ],
        child: LoadView<TransferOverviewCubit, TransferOverview>(
          builder: (context, overview) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (overview.accounts.length > 1)
                FilterChips<String?>(
                  options: [
                    (null, 'All'),
                    for (final account in overview.accounts)
                      (account.id, account.name),
                  ],
                  selected: overview.accountId,
                  onSelected: (id) {
                    context.read<TransferOverviewCubit>().showAccount(id);
                    context.read<TransactionListCubit>().setFilter(_filter(id));
                  },
                ),
              Expanded(
                child: LoadView<TransactionListCubit, TransactionList>(
                  builder: (_, list) => list.entries.isEmpty
                      ? SingleChildScrollView(
                          child: EmptyView(
                            icon: Icons.swap_horiz_rounded,
                            title: 'No transfers yet',
                            message: list.filter.accountId == null
                                ? 'Move money between your accounts, such as '
                                      'taking out cash or paying a card bill.'
                                : 'Nothing moved into or out of this account.',
                          ),
                        )
                      : TransactionHistory(
                          // Starts at the top again after a filter change.
                          key: ValueKey(list.filter),
                          entries: list.entries,
                          accountId: list.filter.accountId,
                          hasFab: true,
                          header: [
                            for (final totals in overview.thisMonth)
                              _MonthCard(
                                totals: totals,
                                isOneAccount: overview.accountId != null,
                              ),
                          ],
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthCard extends StatelessWidget {
  const _MonthCard({required this.totals, required this.isOneAccount});

  final TransferTotals totals;
  final bool isOneAccount;

  @override
  Widget build(BuildContext context) {
    String money(int amount) =>
        context.money(amount, currencyCode: totals.currencyCode);

    // Over all accounts, everything that leaves one arrives in another.
    if (!isOneAccount) {
      return SummaryCard(
        label: 'Moved this month',
        value: money(totals.outMinor),
      );
    }
    return SummaryCard(
      label: 'Balance change from transfers this month',
      value: money(totals.inMinor - totals.outMinor),
      stats: [('In', money(totals.inMinor)), ('Out', money(totals.outMinor))],
    );
  }
}

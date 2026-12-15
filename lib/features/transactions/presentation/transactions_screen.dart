import 'package:finanace_tracker/features/family/presentation/bloc/members_cubit.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/filter_chips.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/presentation/bloc/transaction_list_cubit.dart';
import 'package:finanace_tracker/features/transactions/presentation/transaction_history.dart';
import 'package:finanace_tracker/features/transactions/presentation/transaction_labels.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TransactionsScreen extends StatelessWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Transactions',
      isTab: true,
      actions: [
        IconButton(
          tooltip: 'Search',
          icon: const Icon(Icons.search_rounded),
          onPressed: () => const SearchRoute().push<void>(context),
        ),
      ],
      floatingActionButton: FloatingActionButton.extended(
        // Two tabs have this button, so the default shared tag would clash.
        heroTag: 'add_transaction_from_list',
        onPressed: () => const AddTransactionRoute().push<void>(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add'),
      ),
      body: MultiBlocProvider(
        providers: [
          BlocProvider<TransactionListCubit>(
            create: (_) => getIt<TransactionListCubit>(),
          ),
          BlocProvider<MembersCubit>(create: (_) => getIt<MembersCubit>()),
        ],
        child: LoadView<TransactionListCubit, TransactionList>(
          builder: (context, list) {
            final type = list.filter.type;
            final memberId = list.filter.memberId;
            final members =
                context.watch<MembersCubit>().state?.getOrNull() ?? const [];
            void show(TransactionType? type, String? memberId) => context
                .read<TransactionListCubit>()
                .setFilter(TransactionFilter(type: type, memberId: memberId));

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilterChips<TransactionType?>(
                  options: [
                    (null, 'All'),
                    for (final option in TransactionType.values)
                      (option, option.label),
                  ],
                  selected: type,
                  onSelected: (type) => show(type, memberId),
                ),
                if (members.isNotEmpty)
                  FilterChips<String?>(
                    options: [
                      (null, 'Everyone'),
                      (selfMemberId, selfMemberName),
                      for (final member in members) (member.id, member.name),
                    ],
                    selected: memberId,
                    onSelected: (memberId) => show(type, memberId),
                  ),
                Expanded(
                  child: list.entries.isEmpty
                      ? SingleChildScrollView(
                          child: EmptyView(
                            icon: Icons.receipt_long_outlined,
                            title: type == null && memberId == null
                                ? 'No transactions yet'
                                : 'Nothing here yet',
                            message: memberId != null
                                ? 'No transactions match these filters.'
                                : type == null
                                ? 'Tap Add to record your first one.'
                                : 'You have no ${type.label.toLowerCase()} '
                                      'transactions.',
                          ),
                        )
                      : TransactionHistory(
                          // Starts at the top again after a filter change.
                          key: ValueKey((type, memberId)),
                          entries: list.entries,
                          hasFab: true,
                        ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

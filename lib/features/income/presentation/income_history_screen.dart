import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/presentation/bloc/transaction_list_cubit.dart';
import 'package:finanace_tracker/features/transactions/presentation/transaction_history.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class IncomeHistoryScreen extends StatelessWidget {
  const IncomeHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Income history',
      body: BlocProvider<TransactionListCubit>(
        create: (_) => getIt<TransactionListCubit>()
          ..setFilter(const TransactionFilter(type: TransactionType.income)),
        child: LoadView<TransactionListCubit, TransactionList>(
          builder: (_, list) => list.entries.isEmpty
              ? const SingleChildScrollView(
                  child: EmptyView(
                    icon: Icons.history_rounded,
                    title: 'No income received yet',
                    message: 'Income that you add or confirm appears here.',
                  ),
                )
              : TransactionHistory(entries: list.entries),
        ),
      ),
    );
  }
}

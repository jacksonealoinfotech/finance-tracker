import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/router/navigation_extensions.dart';
import 'package:finanace_tracker/core/widgets/buttons/app_button.dart';
import 'package:finanace_tracker/core/widgets/feedback/app_dialogs.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/income/presentation/bloc/income_source_details_cubit.dart';
import 'package:finanace_tracker/features/income/presentation/income_labels.dart';
import 'package:finanace_tracker/features/income/presentation/salary_schedule_screen.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/presentation/bloc/transaction_list_cubit.dart';
import 'package:finanace_tracker/features/transactions/presentation/transaction_history.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// What is expected from a source, and what it has paid.
class IncomeSourceDetailsScreen extends StatelessWidget {
  const IncomeSourceDetailsScreen({required this.sourceId, super.key});

  final String sourceId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<IncomeSourceDetailsCubit>(
          create: (_) => getIt<IncomeSourceDetailsCubit>(param1: sourceId),
        ),
        BlocProvider<TransactionListCubit>(
          create: (_) =>
              getIt<TransactionListCubit>()
                ..setFilter(TransactionFilter(incomeSourceId: sourceId)),
        ),
      ],
      child: Builder(
        builder: (context) {
          final plan = context
              .watch<IncomeSourceDetailsCubit>()
              .state
              ?.getOrNull();

          return AppPage(
            title: 'Income source',
            actions: [
              if (plan != null) ...[
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () =>
                      EditIncomeSourceRoute(id: sourceId).push<void>(context),
                ),
                _Menu(plan: plan),
              ],
            ],
            body: LoadView<IncomeSourceDetailsCubit, IncomePlan>(
              builder: (_, plan) =>
                  LoadView<TransactionListCubit, TransactionList>(
                    builder: (_, list) => TransactionHistory(
                      entries: list.entries,
                      header: [
                        _Header(plan: plan),
                        if (list.entries.isEmpty)
                          const EmptyView(
                            icon: Icons.history_rounded,
                            title: 'Nothing received yet',
                            message: 'Income from this source appears here.',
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

class _Header extends StatelessWidget {
  const _Header({required this.plan});

  final IncomePlan plan;

  @override
  Widget build(BuildContext context) {
    final source = plan.source;
    final amount = source.defaultAmountMinor;

    return Column(
      spacing: 16,
      children: [
        if (plan.schedule != null)
          ExpectedIncomeSection(plan: plan)
        else
          SummaryCard(
            label: source.isActive ? source.name : '${source.name} (hidden)',
            value: amount == null
                ? source.type.label
                : context.money(
                    amount,
                    currencyCode: plan.account?.currencyCode,
                  ),
            stats: [
              ('Type', source.type.label),
              ('Paid to', plan.account?.name ?? 'Not set'),
            ],
          ),
        if (source.isActive)
          AppButton(
            text: plan.schedule == null
                ? 'Record income received'
                : 'Record extra income',
            variant: plan.schedule == null
                ? ButtonVariant.primary
                : ButtonVariant.outlined,
            isFullWidth: true,
            icon: const Icon(Icons.add_rounded),
            onPressed: () =>
                AddTransactionRoute(incomeSourceId: source.id)
                    .push<void>(context),
          ),
      ],
    );
  }
}

/// Hide or show, and delete if no income was recorded.
class _Menu extends StatelessWidget {
  const _Menu({required this.plan});

  final IncomePlan plan;

  Future<void> _setHidden(
    BuildContext context, {
    required bool isHidden,
  }) async {
    final cubit = context.read<IncomeSourceDetailsCubit>();
    if (isHidden) {
      final confirmed = await AppDialogs.showConfirmDialog(
        context: context,
        title: 'Hide ${plan.source.name}?',
        message:
            'Future payments are no longer expected. Income that you '
            'received stays, and you can show the source again.',
        confirmText: 'Hide',
      );
      if (!confirmed) return;
    }
    switch (await cubit.setHidden(isHidden: isHidden)) {
      case Success():
        MessengerService.showSuccess(
          isHidden ? 'Source hidden' : 'Source shown again',
        );
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await AppDialogs.showConfirmDialog(
      context: context,
      title: 'Delete ${plan.source.name}?',
      message: 'This cannot be undone.',
      confirmText: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    switch (await context.read<IncomeSourceDetailsCubit>().delete()) {
      case Success():
        if (context.mounted) context.popOrFallback();
        MessengerService.showSuccess('Source deleted');
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isActive = plan.source.isActive;

    return PopupMenuButton<VoidCallback>(
      tooltip: 'More',
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: () => _setHidden(context, isHidden: isActive),
          child: Text(isActive ? 'Hide source' : 'Show source'),
        ),
        if (!plan.isInUse)
          PopupMenuItem(
            value: () => _delete(context),
            child: const Text('Delete source'),
          ),
      ],
    );
  }
}

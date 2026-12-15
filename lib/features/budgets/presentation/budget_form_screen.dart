import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/navigation_extensions.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/money_parser.dart';
import 'package:finanace_tracker/core/widgets/feedback/app_dialogs.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';
import 'package:finanace_tracker/features/budgets/presentation/bloc/budget_form_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Adds a monthly budget, or edits the one with [budgetId].
class BudgetFormScreen extends StatelessWidget {
  const BudgetFormScreen({super.key, this.budgetId});

  final String? budgetId;

  Future<void> _delete(BuildContext context, String id) async {
    final confirmed = await AppDialogs.showConfirmDialog(
      context: context,
      title: 'Delete this budget?',
      message: 'Only the limit is removed. Your transactions stay.',
      confirmText: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    switch (await context.read<BudgetFormCubit>().delete(id)) {
      case Success():
        if (context.mounted) context.popOrFallback();
        MessengerService.showSuccess('Budget deleted');
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<BudgetFormCubit>(
      create: (_) => getIt<BudgetFormCubit>(param1: budgetId),
      child: Builder(
        builder: (context) {
          final budget = context
              .watch<BudgetFormCubit>()
              .state
              ?.getOrNull()
              ?.budget;

          return AppPage(
            title: budgetId == null ? 'Add budget' : 'Edit budget',
            actions: [
              if (budget != null)
                IconButton(
                  tooltip: 'Delete',
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => _delete(context, budget.id),
                ),
            ],
            body: LoadView<BudgetFormCubit, BudgetFormData>(
              builder: (_, data) => _BudgetForm(data: data),
            ),
          );
        },
      ),
    );
  }
}

class _BudgetForm extends StatefulWidget {
  const _BudgetForm({required this.data});

  final BudgetFormData data;

  @override
  State<_BudgetForm> createState() => _BudgetFormState();
}

class _BudgetFormState extends State<_BudgetForm> {
  static const _allSpending = 'all';
  static const _allSpendingLabel = 'All spending';

  late final _amount = TextEditingController(
    text: switch (widget.data.budget) {
      final budget? => MoneyParser.format(budget.amountMinor),
      null => null,
    },
  );
  late String? _target = switch (widget.data.budget) {
    final budget? => budget.categoryId ?? _allSpending,
    null => null,
  };

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  BudgetDraft _draft(Map<String, String> names) {
    final budget = widget.data.budget;
    final target = _target!;
    final today = CalendarDate.today();

    return BudgetDraft(
      name: names[target]!,
      amountMinor: MoneyParser.tryParse(_amount.text)!,
      period: BudgetPeriod.monthly,
      startDate: budget?.startDate ?? CalendarDate(today.year, today.month, 1),
      endDate: budget?.endDate,
      categoryId: target == _allSpending ? null : target,
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final names = {
      if (data.canLimitAllSpending) _allSpending: _allSpendingLabel,
      for (final category in data.categories) category.id: category.name,
    };
    final icons = {
      _allSpending: 'wallet',
      for (final category in data.categories) category.id: category.icon,
    };

    return AppForm(
      successMessage: data.budget == null ? 'Budget added' : 'Changes saved',
      onSubmit: () => context.read<BudgetFormCubit>().save(_draft(names)),
      children: [
        ChoiceField(
          label: 'Budget for',
          icon: Icons.category_outlined,
          initialValue: _target,
          options: names.keys.toList(),
          labelOf: (id) => names[id]!,
          iconOf: (id) => iconForKey(icons[id]!),
          onChanged: (id) => _target = id,
        ),
        AmountField(label: 'Monthly limit', controller: _amount),
        Text(
          'Starts again every month. You see a warning from '
          '${BudgetProgress.warningPercent}% of the limit. Categories that '
          'already have a budget are not listed.',
          style: context.text.bodySmall,
        ),
      ],
    );
  }
}

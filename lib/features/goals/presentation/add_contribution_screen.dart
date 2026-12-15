import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/money_parser.dart';
import 'package:finanace_tracker/features/goals/presentation/bloc/goal_details_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Adds money to the goal with [goalId].
class AddContributionScreen extends StatelessWidget {
  const AddContributionScreen({required this.goalId, super.key});

  final String goalId;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Add money',
      body: BlocProvider<GoalDetailsCubit>(
        create: (_) => getIt<GoalDetailsCubit>(param1: goalId),
        child: LoadView<GoalDetailsCubit, GoalDetails>(
          builder: (_, details) => _ContributionForm(details: details),
        ),
      ),
    );
  }
}

class _ContributionForm extends StatefulWidget {
  const _ContributionForm({required this.details});

  final GoalDetails details;

  @override
  State<_ContributionForm> createState() => _ContributionFormState();
}

class _ContributionFormState extends State<_ContributionForm> {
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late CalendarDate _date = widget.details.today;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final goal = widget.details.goal;

    return AppForm(
      successMessage: 'Money added',
      onSubmit: () => context.read<GoalDetailsCubit>().addMoney(
        amountMinor: MoneyParser.tryParse(_amount.text)!,
        date: _date,
        notes: _note.text,
      ),
      children: [
        Text(
          '${goal.name}: ${context.money(goal.remainingMinor)} to go',
          style: context.text.titleMedium,
        ),
        AmountField(controller: _amount),
        DateField(
          label: 'Date',
          initialDate: _date.toDateTime(),
          lastDate: widget.details.today.toDateTime(),
          onChanged: (date) => _date = CalendarDate.fromDateTime(date),
        ),
        NoteField(controller: _note),
        Text(
          'This tracks your progress only. It does not change the balance of '
          'your accounts.',
          style: context.text.bodySmall,
        ),
      ],
    );
  }
}

import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/money_parser.dart';
import 'package:finanace_tracker/features/goals/domain/entities/savings_goal.dart';
import 'package:finanace_tracker/features/goals/presentation/bloc/goal_form_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Adds a savings goal, or edits the one with [goalId].
class GoalFormScreen extends StatelessWidget {
  const GoalFormScreen({super.key, this.goalId});

  final String? goalId;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: goalId == null ? 'Add savings goal' : 'Edit savings goal',
      body: BlocProvider<GoalFormCubit>(
        create: (_) => getIt<GoalFormCubit>(param1: goalId),
        child: LoadView<GoalFormCubit, SavingsGoal?>(
          builder: (_, goal) => _GoalForm(goal: goal),
        ),
      ),
    );
  }
}

class _GoalForm extends StatefulWidget {
  const _GoalForm({required this.goal});

  final SavingsGoal? goal;

  @override
  State<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends State<_GoalForm> {
  final _today = CalendarDate.today();
  late final _name = TextEditingController(text: widget.goal?.name);
  late final _target = TextEditingController(
    text: switch (widget.goal) {
      final goal? => MoneyParser.format(goal.targetAmountMinor),
      null => null,
    },
  );
  final _alreadySaved = TextEditingController(text: '0');
  late final _note = TextEditingController(text: widget.goal?.description);
  late bool _hasDate = widget.goal?.targetDate != null;
  late CalendarDate _date =
      widget.goal?.targetDate ??
      CalendarDate.clamped(_today.year, _today.month + 6, _today.day);

  @override
  void dispose() {
    _name.dispose();
    _target.dispose();
    _alreadySaved.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.goal == null;

    return AppForm(
      successMessage: isNew ? 'Goal added' : 'Changes saved',
      onSubmit: () => context.read<GoalFormCubit>().save(
        SavingsGoalDraft(
          name: _name.text,
          targetAmountMinor: MoneyParser.tryParse(_target.text)!,
          targetDate: _hasDate ? _date : null,
          description: _note.text,
        ),
        alreadySavedMinor: MoneyParser.tryParse(_alreadySaved.text)!,
      ),
      children: [
        NameField(
          label: 'Goal name',
          controller: _name,
          icon: Icons.flag_outlined,
        ),
        AmountField(label: 'Target amount', controller: _target),
        if (isNew)
          AmountField(
            label: 'Already saved',
            controller: _alreadySaved,
            allowZero: true,
          ),
        ToggleTile(
          title: 'Set a target date',
          subtitle: 'Shows how much to save each month',
          initialValue: _hasDate,
          onChanged: (value) => setState(() => _hasDate = value),
        ),
        if (_hasDate)
          DateField(
            label: 'Target date',
            initialDate: _date.toDateTime(),
            // A goal that is overdue keeps its date until it is changed.
            firstDate: (_date < _today ? _date : _today).toDateTime(),
            onChanged: (date) => _date = CalendarDate.fromDateTime(date),
          ),
        NoteField(controller: _note),
      ],
    );
  }
}

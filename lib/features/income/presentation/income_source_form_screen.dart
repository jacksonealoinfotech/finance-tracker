import 'package:finanace_tracker/features/family/presentation/member_field.dart';
import 'package:finanace_tracker/features/schedules/presentation/schedule_labels.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/money_parser.dart';
import 'package:finanace_tracker/features/accounts/presentation/account_field.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/income/presentation/bloc/income_source_form_cubit.dart';
import 'package:finanace_tracker/features/income/presentation/income_labels.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Adds a salary, project or other income, or edits the one with [sourceId].
class IncomeSourceFormScreen extends StatelessWidget {
  const IncomeSourceFormScreen({super.key, this.sourceId, this.initialType});

  final String? sourceId;

  /// The type that a new source starts with.
  final IncomeSourceType? initialType;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: sourceId == null ? 'Add income source' : 'Edit income source',
      body: BlocProvider<IncomeSourceFormCubit>(
        create: (_) => getIt<IncomeSourceFormCubit>(param1: sourceId),
        child: LoadView<IncomeSourceFormCubit, IncomeSourceFormData>(
          builder: (_, data) => data.accounts.isEmpty
              ? const NoAccountView()
              : _IncomeSourceForm(data: data, initialType: initialType),
        ),
      ),
    );
  }
}

class _IncomeSourceForm extends StatefulWidget {
  const _IncomeSourceForm({required this.data, required this.initialType});

  final IncomeSourceFormData data;
  final IncomeSourceType? initialType;

  @override
  State<_IncomeSourceForm> createState() => _IncomeSourceFormState();
}

class _IncomeSourceFormState extends State<_IncomeSourceForm> {
  /// Stands for "does not repeat" in the list of frequencies.
  static const _once = '';

  late final IncomeSource? _source = widget.data.plan?.source;
  late final RecurringSchedule? _schedule = widget.data.plan?.schedule;
  late final _name = TextEditingController(text: _source?.name);
  late final _amount = TextEditingController(
    text: switch (_source?.defaultAmountMinor) {
      final amount? => MoneyParser.format(amount),
      null => null,
    },
  );
  late IncomeSourceType? _type = _source?.type ?? widget.initialType;
  late String? _accountId = _source?.accountId;
  late String? _memberId = _source?.memberId;
  late ScheduleFrequency? _frequency =
      _schedule?.frequency ?? _suggestedFrequency;
  late int? _firstDay = _schedule?.expectedStartDay;
  late int? _lastDay = _schedule?.expectedEndDay;
  late CalendarDate _startDate = _schedule?.startDate ?? CalendarDate.today();

  late bool _hasReminder = _schedule?.reminderEnabled ?? true;

  /// A new salary usually comes every month.
  ScheduleFrequency? get _suggestedFrequency =>
      _source == null && _type == IncomeSourceType.salary
      ? ScheduleFrequency.monthly
      : null;

  bool get _isMonthly => _frequency == ScheduleFrequency.monthly;

  String? get _selectedAccountId {
    final accounts = widget.data.accounts;
    return _accountId ?? (accounts.length == 1 ? accounts.single.id : null);
  }

  @override
  void dispose() {
    _name.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<Result<Object?>> _save() {
    final frequency = _frequency;

    return context.read<IncomeSourceFormCubit>().save(
      IncomeSourceDraft(
        name: _name.text,
        type: _type!,
        description: _source?.description,
        defaultAmountMinor: MoneyParser.tryParse(_amount.text),
        accountId: _selectedAccountId,
        memberId: _memberId,
      ),
      frequency == null
          ? null
          : IncomeScheduleDraft(
              frequency: frequency,
              startDate: _startDate,
              expectedStartDay: _isMonthly ? _firstDay : null,
              expectedEndDay: _isMonthly ? _lastDay : null,
              hasReminder: _hasReminder,
            ),
    );
  }

  Widget _dayField(String label, int? value, ValueChanged<int> onChanged) =>
      ChoiceField(
        label: label,
        icon: Icons.event_outlined,
        initialValue: value?.toString(),
        options: [for (var day = 1; day <= 31; day++) '$day'],
        labelOf: (day) => 'Day $day',
        onChanged: (day) => setState(() => onChanged(int.parse(day!))),
      );

  @override
  Widget build(BuildContext context) {
    final repeats = _frequency != null;

    return AppForm(
      successMessage: _source == null ? 'Income source added' : 'Changes saved',
      onSubmit: _save,
      children: [
        ChoiceField(
          label: 'Type',
          icon: Icons.category_outlined,
          initialValue: _type?.name,
          options: [for (final type in IncomeSourceType.values) type.name],
          labelOf: (name) => IncomeSourceType.values.byName(name).label,
          iconOf: (name) => IncomeSourceType.values.byName(name).icon,
          onChanged: (name) => setState(() {
            _type = IncomeSourceType.values.byName(name!);
            _frequency ??= _suggestedFrequency;
          }),
        ),
        NameField(
          label: switch (_type) {
            IncomeSourceType.salary => 'Employer',
            IncomeSourceType.project => 'Project or client',
            _ => 'Source name',
          },
          controller: _name,
          icon: Icons.work_outline_rounded,
        ),
        if (widget.data.members.isNotEmpty)
          MemberField(
            label: 'Whose income',
            members: widget.data.members,
            value: _memberId,
            onChanged: (id) => _memberId = id,
          ),
        AmountField(
          label: repeats ? 'Expected amount' : 'Expected amount (optional)',
          controller: _amount,
          isRequired: repeats,
        ),
        AccountField(
          label: 'Paid to',
          accounts: widget.data.accounts,
          value: _selectedAccountId,
          onChanged: (id) => setState(() => _accountId = id),
        ),
        ChoiceField(
          label: 'How often',
          icon: Icons.repeat_rounded,
          initialValue: _frequency?.name ?? _once,
          options: [
            _once,
            for (final frequency in ScheduleFrequency.values)
              // Only kept if it was already chosen.
              if (frequency != ScheduleFrequency.daily ||
                  _frequency == frequency)
                frequency.name,
          ],
          labelOf: (name) => name == _once
              ? 'Does not repeat'
              : ScheduleFrequency.values.byName(name).label,
          onChanged: (name) => setState(
            () => _frequency = name == _once
                ? null
                : ScheduleFrequency.values.byName(name!),
          ),
        ),
        if (_isMonthly) ...[
          _dayField('Arrives from', _firstDay, (day) => _firstDay = day),
          _dayField('Arrives by', _lastDay, (day) => _lastDay = day),
        ],
        if (repeats) ...[
          DateField(
            label: _isMonthly ? 'Starting from' : 'First expected on',
            initialDate: _startDate.toDateTime(),
            onChanged: (date) => _startDate = CalendarDate.fromDateTime(date),
          ),
          ToggleTile(
            title: 'Remind me',
            subtitle: 'On the day it is expected',
            initialValue: _hasReminder,
            onChanged: (isOn) => _hasReminder = isOn,
          ),
          Text(
            'Each payment is prepared for you, and counts as income once you '
            'confirm that it arrived.'
            '${_isMonthly ? ' From 28 to 3 means it can arrive in the next '
                      'month. Short months use their last day.' : ''}',
            style: context.text.bodySmall,
          ),
        ],
      ],
    );
  }
}

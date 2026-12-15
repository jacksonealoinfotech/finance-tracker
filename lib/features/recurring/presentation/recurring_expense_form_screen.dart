import 'package:finanace_tracker/features/family/presentation/member_field.dart';
import 'package:finanace_tracker/core/database/seed_data.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/money_parser.dart';
import 'package:finanace_tracker/features/accounts/presentation/account_field.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/presentation/bloc/expense_form_cubit.dart';
import 'package:finanace_tracker/features/schedules/presentation/reminder_field.dart';
import 'package:finanace_tracker/features/schedules/presentation/schedule_labels.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Adds rent, a subscription or another bill, or edits the one with
/// [scheduleId].
class RecurringExpenseFormScreen extends StatelessWidget {
  const RecurringExpenseFormScreen({super.key, this.scheduleId});

  final String? scheduleId;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: scheduleId == null
          ? 'Add recurring expense'
          : 'Edit recurring expense',
      body: BlocProvider<ExpenseFormCubit>(
        create: (_) => getIt<ExpenseFormCubit>(param1: scheduleId),
        child: LoadView<ExpenseFormCubit, ExpenseFormData>(
          builder: (_, data) => data.accounts.isEmpty
              ? const NoAccountView()
              : _RecurringExpenseForm(data),
        ),
      ),
    );
  }
}

typedef _Repeat = (ScheduleFrequency frequency, int interval);

class _RecurringExpenseForm extends StatefulWidget {
  const _RecurringExpenseForm(this.data);

  final ExpenseFormData data;

  @override
  State<_RecurringExpenseForm> createState() => _RecurringExpenseFormState();
}

class _RecurringExpenseFormState extends State<_RecurringExpenseForm> {
  late final RecurringSchedule? _original = widget.data.plan?.schedule;

  /// The dates of recorded payments cannot change.
  late final bool _hasPayments = (widget.data.plan?.paidCount ?? 0) > 0;
  late final _name = TextEditingController(text: _original?.name);
  late final _note = TextEditingController(text: _original?.notes);
  late final _amount = TextEditingController(
    text: switch (_original?.amountMinor) {
      final amount? => MoneyParser.format(amount),
      null => null,
    },
  );
  late String? _categoryId = widget.data.plan?.transactionCategory.id;
  late String? _accountId = _original?.accountId ?? _onlyAccountId;
  late String? _memberId = _original?.memberId;
  late _Repeat _repeat = (
    _original?.frequency ?? ScheduleFrequency.monthly,
    _original?.intervalCount ?? 1,
  );
  late CalendarDate _startDate = _original?.startDate ?? CalendarDate.today();
  late int? _reminderDays = switch (_original) {
    null => 1,
    final original when original.reminderEnabled => original.reminderDaysBefore,
    _ => null,
  };

  late final Map<String, _Repeat> _repeats = {
    for (final (frequency, interval) in {
      (ScheduleFrequency.weekly, 1),
      (ScheduleFrequency.monthly, 1),
      (ScheduleFrequency.monthly, 3),
      (ScheduleFrequency.monthly, 6),
      (ScheduleFrequency.yearly, 1),
      _repeat,
    })
      repeatLabel(frequency, interval): (frequency, interval),
  };

  String? get _onlyAccountId {
    final accounts = widget.data.accounts;
    return accounts.length == 1 ? accounts.single.id : null;
  }

  @override
  void dispose() {
    _name.dispose();
    _note.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<Result<Object?>> _save() {
    final (frequency, interval) = _repeat;

    return context.read<ExpenseFormCubit>().save(
      RecurringScheduleDraft(
        name: _name.text,
        type: ScheduleType.expense,
        category: switch (_categoryId) {
          DefaultCategoryIds.rent => ScheduleCategory.rent,
          DefaultCategoryIds.subscriptions => ScheduleCategory.subscription,
          DefaultCategoryIds.insurance => ScheduleCategory.insurance,
          _ => ScheduleCategory.other,
        },
        categoryId: _categoryId,
        amountMinor: MoneyParser.tryParse(_amount.text)!,
        accountId: _accountId!,
        memberId: _memberId,
        frequency: frequency,
        intervalCount: interval,
        startDate: _startDate,
        endDate: _original?.endDate,
        dueDay: _original?.dueDay,
        totalInstallments: _original?.totalInstallments,
        installmentsPaidBefore: _original?.installmentsPaidBefore ?? 0,
        reminderEnabled: _reminderDays != null,
        reminderDaysBefore: _reminderDays ?? _original?.reminderDaysBefore ?? 1,
        notes: _note.text,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (frequency, interval) = _repeat;
    final categories = {
      for (final category in widget.data.categories)
        // Loans have their own page.
        if (category.id != DefaultCategoryIds.emi || category.id == _categoryId)
          category.id: category,
    };

    return AppForm(
      successMessage: _original == null
          ? 'Recurring expense added'
          : 'Changes saved',
      onSubmit: _save,
      children: [
        NameField(label: 'Expense name', controller: _name),
        ChoiceField(
          label: 'Category',
          icon: Icons.category_outlined,
          initialValue: _categoryId,
          options: categories.keys.toList(),
          labelOf: (id) => categories[id]!.name,
          iconOf: (id) => iconForKey(categories[id]!.icon),
          onChanged: (id) => setState(() => _categoryId = id),
        ),
        AmountField(controller: _amount),
        AccountField(
          label: 'Paid from',
          accounts: widget.data.accounts,
          value: _accountId,
          onChanged: (id) => setState(() => _accountId = id),
        ),
        if (widget.data.members.isNotEmpty)
          MemberField(
            label: 'Whose expense',
            members: widget.data.members,
            value: _memberId,
            onChanged: (id) => _memberId = id,
          ),
        if (_hasPayments)
          Text(
            'How often it repeats and the due date cannot change, because you '
            'already recorded a payment. Stop this expense and add a new one '
            'instead.',
            style: context.text.bodySmall,
          )
        else ...[
          ChoiceField(
            label: 'How often',
            icon: Icons.repeat_rounded,
            initialValue: repeatLabel(frequency, interval),
            options: _repeats.keys.toList(),
            onChanged: (label) => setState(() => _repeat = _repeats[label]!),
          ),
          DateField(
            label: 'Next due date',
            initialDate: _startDate.toDateTime(),
            onChanged: (date) => _startDate = CalendarDate.fromDateTime(date),
          ),
        ],
        ReminderField(
          daysBefore: _reminderDays,
          onChanged: (days) => setState(() => _reminderDays = days),
        ),
        NoteField(controller: _note),
        Text(
          'Each payment counts as an expense once you confirm that it is paid.',
          style: context.text.bodySmall,
        ),
      ],
    );
  }
}

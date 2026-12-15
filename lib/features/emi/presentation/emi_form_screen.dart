import 'package:finanace_tracker/features/family/presentation/member_field.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/money_parser.dart';
import 'package:finanace_tracker/features/accounts/presentation/account_field.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/presentation/bloc/expense_form_cubit.dart';
import 'package:finanace_tracker/features/schedules/presentation/reminder_field.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Adds an EMI, or edits the one with [scheduleId].
class EmiFormScreen extends StatelessWidget {
  const EmiFormScreen({super.key, this.scheduleId});

  final String? scheduleId;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: scheduleId == null ? 'Add EMI' : 'Edit EMI',
      body: BlocProvider<ExpenseFormCubit>(
        create: (_) => getIt<ExpenseFormCubit>(param1: scheduleId),
        child: LoadView<ExpenseFormCubit, ExpenseFormData>(
          builder: (_, data) =>
              data.accounts.isEmpty ? const NoAccountView() : _EmiForm(data),
        ),
      ),
    );
  }
}

class _EmiForm extends StatefulWidget {
  const _EmiForm(this.data);

  final ExpenseFormData data;

  @override
  State<_EmiForm> createState() => _EmiFormState();
}

class _EmiFormState extends State<_EmiForm> {
  static const _maxInstallments = 480;

  late final RecurringSchedule? _original = widget.data.plan?.schedule;

  /// The dates and numbers of recorded payments cannot change.
  late final bool _hasPayments = (widget.data.plan?.paidCount ?? 0) > 0;
  late final _name = TextEditingController(text: _original?.name);
  late final _lender = TextEditingController(text: _original?.lenderName);
  late final _note = TextEditingController(text: _original?.notes);
  late final _amount = TextEditingController(
    text: switch (_original?.amountMinor) {
      final amount? => MoneyParser.format(amount),
      null => null,
    },
  );
  late final _total = TextEditingController(
    text: _original?.totalInstallments?.toString(),
  );
  late final _paidBefore = TextEditingController(
    text: '${_original?.installmentsPaidBefore ?? 0}',
  );
  late String? _accountId = _original?.accountId ?? _onlyAccountId;
  late String? _memberId = _original?.memberId;
  late CalendarDate _startDate = _original?.startDate ?? CalendarDate.today();
  late int? _reminderDays = switch (_original) {
    null => 1,
    final original when original.reminderEnabled => original.reminderDaysBefore,
    _ => null,
  };

  String? get _onlyAccountId {
    final accounts = widget.data.accounts;
    return accounts.length == 1 ? accounts.single.id : null;
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _lender,
      _note,
      _amount,
      _total,
      _paidBefore,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<Result<Object?>> _save() => context.read<ExpenseFormCubit>().save(
    RecurringScheduleDraft(
      name: _name.text,
      type: ScheduleType.expense,
      category: ScheduleCategory.emi,
      amountMinor: MoneyParser.tryParse(_amount.text)!,
      accountId: _accountId!,
      memberId: _memberId,
      categoryId: _original?.categoryId,
      frequency: _original?.frequency ?? ScheduleFrequency.monthly,
      intervalCount: _original?.intervalCount ?? 1,
      startDate: _startDate,
      endDate: _original?.endDate,
      dueDay: _original?.dueDay,
      totalInstallments: int.parse(_total.text),
      installmentsPaidBefore: int.tryParse(_paidBefore.text) ?? 0,
      lenderName: _lender.text,
      reminderEnabled: _reminderDays != null,
      reminderDaysBefore: _reminderDays ?? _original?.reminderDaysBefore ?? 1,
      notes: _note.text,
    ),
  );

  @override
  Widget build(BuildContext context) {
    return AppForm(
      successMessage: _original == null ? 'EMI added' : 'Changes saved',
      onSubmit: _save,
      children: [
        NameField(label: 'Loan name', controller: _name),
        NameField(
          label: 'Lender (optional)',
          controller: _lender,
          icon: Icons.account_balance_outlined,
          isRequired: false,
        ),
        AmountField(label: 'Monthly installment', controller: _amount),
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
        CountField(
          label: 'Total installments',
          controller: _total,
          validator: (count) =>
              count == null || count < 1 || count > _maxInstallments
              ? 'Enter 1 to $_maxInstallments'
              : null,
        ),
        if (_hasPayments)
          Text(
            'The due date and earlier installments cannot change, because you '
            'already recorded a payment.',
            style: context.text.bodySmall,
          )
        else ...[
          CountField(
            label: 'Already paid',
            controller: _paidBefore,
            icon: Icons.done_all_rounded,
            validator: (count) {
              final total = int.tryParse(_total.text);
              return total != null && (count ?? 0) >= total
                  ? 'Must be less than the total'
                  : null;
            },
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
          'All remaining installments are prepared for you. Each one counts '
          'as an expense once you confirm that it is paid.',
          style: context.text.bodySmall,
        ),
      ],
    );
  }
}

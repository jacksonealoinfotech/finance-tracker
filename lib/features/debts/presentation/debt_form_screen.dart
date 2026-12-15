import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/money_parser.dart';
import 'package:finanace_tracker/features/accounts/presentation/account_field.dart';
import 'package:finanace_tracker/features/debts/domain/entities/debt.dart';
import 'package:finanace_tracker/features/debts/presentation/bloc/debt_form_cubit.dart';
import 'package:finanace_tracker/features/family/presentation/member_field.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Adds borrowed money, or edits the debt with [debtId].
class DebtFormScreen extends StatelessWidget {
  const DebtFormScreen({super.key, this.debtId});

  final String? debtId;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: debtId == null ? 'Add borrowed money' : 'Edit borrowed money',
      body: BlocProvider<DebtFormCubit>(
        create: (_) => getIt<DebtFormCubit>(param1: debtId),
        child: LoadView<DebtFormCubit, DebtFormData>(
          builder: (_, data) => _DebtForm(data: data),
        ),
      ),
    );
  }
}

class _DebtForm extends StatefulWidget {
  const _DebtForm({required this.data});

  final DebtFormData data;

  @override
  State<_DebtForm> createState() => _DebtFormState();
}

class _DebtFormState extends State<_DebtForm> {
  final _today = CalendarDate.today();
  late final Debt? _original = widget.data.debt;
  late final _lender = TextEditingController(text: _original?.lenderName);
  late final _amount = TextEditingController(
    text: switch (_original?.amountMinor) {
      final amount? => MoneyParser.format(amount),
      null => null,
    },
  );
  final _alreadyPaid = TextEditingController(text: '0');
  late final _note = TextEditingController(text: _original?.notes);
  late String? _memberId = _original?.memberId;
  late CalendarDate _borrowedOn = _original?.borrowedOn ?? _today;
  late bool _hasDueDate = _original?.dueDate != null;
  late CalendarDate _dueDate =
      _original?.dueDate ??
      CalendarDate.clamped(_today.year, _today.month + 1, _today.day);
  bool _isReceived = false;
  late String? _accountId = widget.data.accounts.length == 1
      ? widget.data.accounts.single.id
      : null;

  @override
  void dispose() {
    _lender.dispose();
    _amount.dispose();
    _alreadyPaid.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<Result<Object?>> _save() => context.read<DebtFormCubit>().save(
    DebtDraft(
      lenderName: _lender.text,
      amountMinor: MoneyParser.tryParse(_amount.text)!,
      borrowedOn: _borrowedOn,
      dueDate: _hasDueDate ? _dueDate : null,
      memberId: _memberId,
      notes: _note.text,
    ),
    receivedInAccountId: _isReceived ? _accountId : null,
    alreadyPaidMinor: MoneyParser.tryParse(_alreadyPaid.text)!,
  );

  @override
  Widget build(BuildContext context) {
    final isNew = _original == null;

    return AppForm(
      successMessage: isNew ? 'Borrowed money added' : 'Changes saved',
      onSubmit: _save,
      children: [
        NameField(
          label: 'Borrowed from',
          controller: _lender,
          icon: Icons.person_outline_rounded,
        ),
        AmountField(label: 'Amount to pay back', controller: _amount),
        if (isNew)
          AmountField(
            label: 'Already paid',
            controller: _alreadyPaid,
            allowZero: true,
          ),
        if (widget.data.members.isNotEmpty)
          MemberField(
            label: 'Who borrowed it',
            members: widget.data.members,
            value: _memberId,
            onChanged: (id) => _memberId = id,
          ),
        DateField(
          label: 'Borrowed on',
          initialDate: _borrowedOn.toDateTime(),
          lastDate: _today.toDateTime(),
          onChanged: (date) => setState(() {
            _borrowedOn = CalendarDate.fromDateTime(date);
            if (_dueDate < _borrowedOn) _dueDate = _borrowedOn;
          }),
        ),
        ToggleTile(
          title: 'Set a due date',
          subtitle: 'You get a reminder the day before',
          initialValue: _hasDueDate,
          onChanged: (value) => setState(() => _hasDueDate = value),
        ),
        if (_hasDueDate)
          DateField(
            // A new key shows a date that moved with the borrowing date.
            key: ValueKey(_borrowedOn),
            label: 'Due date',
            initialDate: _dueDate.toDateTime(),
            firstDate: _borrowedOn.toDateTime(),
            onChanged: (date) => _dueDate = CalendarDate.fromDateTime(date),
          ),
        if (isNew && widget.data.accounts.isNotEmpty) ...[
          ToggleTile(
            title: 'Add the money to an account',
            subtitle: 'Raises its balance, without counting as income',
            initialValue: _isReceived,
            onChanged: (value) => setState(() => _isReceived = value),
          ),
          if (_isReceived)
            AccountField(
              label: 'Received in',
              accounts: widget.data.accounts,
              value: _accountId,
              onChanged: (id) => _accountId = id,
            ),
        ],
        NoteField(controller: _note),
      ],
    );
  }
}

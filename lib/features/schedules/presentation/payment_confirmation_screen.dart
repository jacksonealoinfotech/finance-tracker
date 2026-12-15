import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/router/navigation_extensions.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/money_parser.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/accounts/presentation/account_field.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/presentation/bloc/payment_confirmation_cubit.dart';
import 'package:finanace_tracker/features/schedules/presentation/schedule_labels.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Records a scheduled expense once it is paid, or an expected income once it
/// has arrived.
class PaymentConfirmationScreen extends StatelessWidget {
  const PaymentConfirmationScreen({required this.occurrenceId, super.key});

  final String occurrenceId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PaymentConfirmationCubit>(
      create: (_) => getIt<PaymentConfirmationCubit>(param1: occurrenceId),
      child: Builder(
        builder: (context) {
          final payment = context
              .watch<PaymentConfirmationCubit>()
              .state
              ?.getOrNull();

          return AppPage(
            title: payment?.schedule.type == ScheduleType.income
                ? 'Confirm income'
                : 'Confirm payment',
            body: LoadView<PaymentConfirmationCubit, ExpectedPayment>(
              builder: (_, payment) => payment.occurrence.status.isOpen
                  ? _ConfirmationForm(payment: payment)
                  : _ClosedPayment(payment: payment),
            ),
          );
        },
      ),
    );
  }
}

class _ClosedPayment extends StatelessWidget {
  const _ClosedPayment({required this.payment});

  final ExpectedPayment payment;

  Future<void> _reopen(BuildContext context) async {
    final result = await context.read<PaymentConfirmationCubit>().undoSkip();
    if (result case FailureResult(:final failure)) {
      MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final transactionId = payment.occurrence.transactionId;

    return SingleChildScrollView(
      child: transactionId != null
          ? EmptyView(
              icon: Icons.check_circle_outline_rounded,
              title: 'Already confirmed',
              message: '${payment.schedule.name} was recorded.',
              actionText: 'View transaction',
              onAction: () =>
                  TransactionDetailsRoute(id: transactionId)
                      .push<void>(context),
            )
          : EmptyView(
              icon: Icons.event_busy_outlined,
              title: 'This payment was skipped',
              message: 'Nothing was recorded for it.',
              actionText: 'Undo skip',
              onAction: () => _reopen(context),
            ),
    );
  }
}

class _ConfirmationForm extends StatefulWidget {
  const _ConfirmationForm({required this.payment});

  final ExpectedPayment payment;

  @override
  State<_ConfirmationForm> createState() => _ConfirmationFormState();
}

class _ConfirmationFormState extends State<_ConfirmationForm> {
  late final _amount = TextEditingController(
    text: MoneyParser.format(widget.payment.occurrence.expectedAmountMinor),
  );
  final _note = TextEditingController();
  late String _accountId = widget.payment.schedule.accountId;
  CalendarDate _date = CalendarDate.today();

  bool get _isIncome => widget.payment.schedule.type == ScheduleType.income;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _skip() async {
    final cubit = context.read<PaymentConfirmationCubit>();
    switch (await cubit.skip()) {
      case Success():
        if (mounted) context.popOrFallback();
        MessengerService.showSnackBar(
          message: _isIncome
              ? 'Skipped. No income was recorded.'
              : 'Skipped. No expense was recorded.',
          action: SnackBarAction(label: 'Undo', onPressed: cubit.undoSkip),
        );
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (:occurrence, :schedule, :accounts) = widget.payment;

    return AppForm(
      submitText: _isIncome ? 'Confirm received' : 'Mark as paid',
      successMessage: _isIncome ? 'Income recorded' : 'Payment recorded',
      onSubmit: () => context.read<PaymentConfirmationCubit>().confirm(
        amountMinor: MoneyParser.tryParse(_amount.text)!,
        date: _date,
        accountId: _accountId,
        note: _note.text,
      ),
      children: [
        DetailCard(
          rows: [
            (_isIncome ? 'From' : 'For', schedule.name),
            (
              _isIncome ? 'Expected' : 'Due',
              schedule.expectedDates(context, occurrence),
            ),
            if (schedule.totalInstallments case final total?)
              ('Installment', '${occurrence.installmentNumber} of $total'),
          ],
        ),
        AmountField(
          label: _isIncome ? 'Amount received' : 'Amount paid',
          controller: _amount,
        ),
        AccountField(
          label: _isIncome ? 'Paid to' : 'Paid from',
          accounts: accounts,
          value: _accountId,
          onChanged: (id) => setState(() => _accountId = id!),
        ),
        DateField(
          label: _isIncome ? 'Date received' : 'Date paid',
          initialDate: _date.toDateTime(),
          lastDate: CalendarDate.today().toDateTime(),
          onChanged: (date) => _date = CalendarDate.fromDateTime(date),
        ),
        NoteField(controller: _note),
        TextButton(
          onPressed: _skip,
          child: Text(
            _isIncome
                ? 'It did not arrive, skip this one'
                : 'Skip this payment',
          ),
        ),
      ],
    );
  }
}

import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/money_parser.dart';
import 'package:finanace_tracker/features/accounts/presentation/account_labels.dart';
import 'package:finanace_tracker/features/debts/presentation/bloc/debt_details_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Records money that was paid back for the debt with [debtId].
class DebtPaymentScreen extends StatelessWidget {
  const DebtPaymentScreen({required this.debtId, super.key});

  final String debtId;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Add payment',
      body: BlocProvider<DebtDetailsCubit>(
        create: (_) => getIt<DebtDetailsCubit>(param1: debtId),
        child: LoadView<DebtDetailsCubit, DebtDetails>(
          builder: (_, details) => _PaymentForm(details: details),
        ),
      ),
    );
  }
}

class _PaymentForm extends StatefulWidget {
  const _PaymentForm({required this.details});

  final DebtDetails details;

  @override
  State<_PaymentForm> createState() => _PaymentFormState();
}

class _PaymentFormState extends State<_PaymentForm> {
  /// Stands for a payment that does not come from an account.
  static const _noAccount = '';

  final _amount = TextEditingController();
  final _note = TextEditingController();
  late CalendarDate _date = widget.details.today;
  late String? _account = switch (widget.details.accounts) {
    [] => _noAccount,
    [final only] => only.id,
    _ => null,
  };

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (:today, :debt, :payments, :accounts) = widget.details;
    final byId = {for (final account in accounts) account.id: account};

    return AppForm(
      successMessage: 'Payment added',
      onSubmit: () => context.read<DebtDetailsCubit>().pay(
        amountMinor: MoneyParser.tryParse(_amount.text)!,
        date: _date,
        accountId: _account == _noAccount ? null : _account,
        notes: _note.text,
      ),
      children: [
        Text(
          '${debt.lenderName}: '
          '${context.money(debt.remainingMinor, currencyCode: debt.currencyCode)}'
          ' pending',
          style: context.text.titleMedium,
        ),
        AmountField(label: 'Amount paid', controller: _amount),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            onPressed: () =>
                _amount.text = MoneyParser.format(debt.remainingMinor),
            icon: const Icon(Icons.done_all_rounded),
            label: const Text('Pay everything'),
          ),
        ),
        ChoiceField(
          label: 'Paid from',
          icon: Icons.account_balance_wallet_outlined,
          initialValue: _account,
          options: [...byId.keys, _noAccount],
          labelOf: (id) => byId[id]?.name ?? 'No account',
          iconOf: (id) => byId[id]?.type.icon ?? Icons.money_off_rounded,
          onChanged: (id) => _account = id,
        ),
        DateField(
          label: 'Date paid',
          initialDate: _date.toDateTime(),
          firstDate: debt.borrowedOn.toDateTime(),
          lastDate: today.toDateTime(),
          onChanged: (date) => _date = CalendarDate.fromDateTime(date),
        ),
        NoteField(controller: _note),
        Text(
          'The balance of the account goes down. It does not count as an '
          'expense, because what you bought with the money already does.',
          style: context.text.bodySmall,
        ),
      ],
    );
  }
}

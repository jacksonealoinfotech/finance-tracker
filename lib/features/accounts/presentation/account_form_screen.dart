import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/utils/money_parser.dart';
import 'package:finanace_tracker/core/widgets/inputs/app_text_field.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/presentation/account_labels.dart';
import 'package:finanace_tracker/features/accounts/presentation/bloc/account_form_cubit.dart';
import 'package:finanace_tracker/features/profile/presentation/profile_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Adds an account, or edits the one with [accountId].
class AccountFormScreen extends StatelessWidget {
  const AccountFormScreen({super.key, this.accountId, this.initialType});

  final String? accountId;

  /// The type that a new account starts with.
  final AccountType? initialType;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: accountId == null ? 'Add account' : 'Edit account',
      body: BlocProvider<AccountFormCubit>(
        create: (_) => getIt<AccountFormCubit>(param1: accountId),
        child: LoadView<AccountFormCubit, Account?>(
          builder: (_, account) =>
              _AccountForm(account: account, initialType: initialType),
        ),
      ),
    );
  }
}

class _AccountForm extends StatefulWidget {
  const _AccountForm({required this.account, required this.initialType});

  final Account? account;
  final AccountType? initialType;

  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm> {
  late final _name = TextEditingController(
    text:
        widget.account?.name ??
        (widget.initialType == AccountType.cash ? 'Cash' : null),
  );
  late final _institution = TextEditingController(
    text: widget.account?.institutionName,
  );
  late final _lastFour = TextEditingController(
    text: widget.account?.lastFourDigits,
  );
  late final _openingBalance = TextEditingController(
    text: switch (widget.account) {
      final account? => MoneyParser.format(account.openingBalanceMinor.abs()),
      null => '0',
    },
  );
  late AccountType? _type = widget.account?.type ?? widget.initialType;

  @override
  void dispose() {
    _name.dispose();
    _institution.dispose();
    _lastFour.dispose();
    _openingBalance.dispose();
    super.dispose();
  }

  AccountDraft _draft() {
    final account = widget.account;
    final type = _type!;
    final entered = MoneyParser.tryParse(_openingBalance.text)!;

    return AccountDraft(
      name: _name.text,
      type: type,
      institutionName: type.hasBankDetails ? _institution.text : null,
      lastFourDigits: type.hasBankDetails ? _lastFour.text : null,
      // Money owed on a card is stored as a negative balance.
      openingBalanceMinor: type == AccountType.creditCard ? -entered : entered,
      currencyCode:
          account?.currencyCode ??
          (context.read<ProfileCubit>().state?.currency ?? AppCurrency.inr)
              .code,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.account == null;

    return AppForm(
      successMessage: isNew ? 'Account added' : 'Changes saved',
      onSubmit: () => context.read<AccountFormCubit>().save(_draft()),
      children: [
        NameField(label: 'Account name', controller: _name),
        ChoiceField(
          label: 'Account type',
          icon: Icons.account_balance_wallet_outlined,
          initialValue: _type?.name,
          options: [for (final type in AccountType.values) type.name],
          labelOf: (name) => AccountType.values.byName(name).label,
          iconOf: (name) => AccountType.values.byName(name).icon,
          onChanged: (name) =>
              setState(() => _type = AccountType.values.byName(name!)),
        ),
        if (_type?.hasBankDetails ?? false) ...[
          NameField(
            label: 'Bank name (optional)',
            controller: _institution,
            icon: Icons.account_balance_outlined,
            isRequired: false,
          ),
          AppTextField(
            controller: _lastFour,
            labelText: 'Last 4 digits (optional)',
            prefixIcon: const Icon(Icons.pin_outlined),
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(4),
            ],
            validator: (value) =>
                [0, 4].contains(value?.length ?? 0) ? null : 'Enter 4 digits',
          ),
        ],
        AmountField(
          label: _type == AccountType.creditCard
              ? 'Opening amount owed'
              : 'Opening balance',
          controller: _openingBalance,
          allowZero: true,
        ),
        Text(
          'What the account had before its first transaction in this app. '
          'Transactions are added to it.',
          style: context.text.bodySmall,
        ),
      ],
    );
  }
}

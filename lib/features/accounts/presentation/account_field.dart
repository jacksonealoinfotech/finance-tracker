import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/presentation/account_labels.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:flutter/material.dart';

/// Dropdown for choosing an account by id.
class AccountField extends StatelessWidget {
  const AccountField({
    required this.accounts,
    required this.value,
    required this.onChanged,
    super.key,
    this.label = 'Account',
    this.icon = Icons.account_balance_wallet_outlined,
    this.validator,
    this.helperText,
  });

  final List<Account> accounts;
  final String? value;
  final ValueChanged<String?> onChanged;
  final String label;
  final IconData icon;
  final String? Function(String id)? validator;
  final String? helperText;

  @override
  Widget build(BuildContext context) {
    final byId = {for (final account in accounts) account.id: account};

    return ChoiceField(
      label: label,
      icon: icon,
      initialValue: value,
      options: byId.keys.toList(),
      labelOf: (id) => byId[id]!.name,
      iconOf: (id) => byId[id]!.type.icon,
      onChanged: onChanged,
      validator: validator,
      helperText: helperText,
    );
  }
}

/// Shown in place of a form that needs an account when there is none.
class NoAccountView extends StatelessWidget {
  const NoAccountView({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      child: EmptyView(
        icon: Icons.account_balance_wallet_outlined,
        title: 'Add an account first',
        message: 'Money belongs to an account, such as cash or your bank.',
        actionText: 'Add account',
        onAction: () => const AddAccountRoute().push<void>(context),
      ),
    );
  }
}

import 'package:finanace_tracker/core/widgets/glass/glass_dialog.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/profile/presentation/profile_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/choice_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Lets the user choose another currency, and what happens to the accounts
/// that they already have.
Future<void> changeCurrency(BuildContext context) async {
  final cubit = context.read<ProfileCubit>();
  final current = cubit.state?.currency;
  if (current == null) return;

  final chosen = await showChoiceSheet(
    context: context,
    title: 'Currency',
    options: AppCurrency.values,
    labelOf: (currency) => '${currency.label} (${currency.symbol.trim()})',
    selected: current,
  );
  if (chosen == null || chosen == current) return;

  final int accounts;
  switch (await cubit.countAccounts(current)) {
    case FailureResult(:final failure):
      MessengerService.showError(failure.message);
      return;
    case Success(:final data):
      accounts = data;
  }
  if (!context.mounted) return;

  final includeAccounts = accounts == 0
      ? false
      : await _askAboutAccounts(context, accounts, from: current, to: chosen);
  if (includeAccounts == null) return;

  final result = await cubit.changeCurrency(
    chosen,
    includeAccounts: includeAccounts,
  );
  switch (result) {
    case Success():
      MessengerService.showSuccess('Currency changed to ${chosen.label}');
    case FailureResult(:final failure):
      MessengerService.showError(failure.message);
  }
}

/// Whether the accounts change too; `null` when the user cancelled.
Future<bool?> _askAboutAccounts(
  BuildContext context,
  int count, {
  required AppCurrency from,
  required AppCurrency to,
}) {
  final accounts = count == 1 ? '1 account' : '$count accounts';
  return showGlassDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text('Change to ${to.label}?'),
      content: Text(
        'You have $accounts in ${from.code}. Amounts are not converted: if '
        'you change existing accounts, ${from.symbol}100 becomes '
        '${to.symbol}100.\n\n'
        'If you keep them in ${from.code}, only new accounts use ${to.code}, '
        'and budgets count only ${to.code} accounts.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Only new accounts'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Change all accounts'),
        ),
      ],
    ),
  );
}

import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/usecases/get_account_balances.dart';
import 'package:finanace_tracker/features/accounts/presentation/account_labels.dart';
import 'package:finanace_tracker/features/accounts/presentation/bloc/accounts_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Accounts',
      actions: [
        IconButton(
          tooltip: 'Transfer money',
          icon: const Icon(Icons.swap_horiz_rounded),
          onPressed: () => const TransferRoute().push<void>(context),
        ),
      ],
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => const AddAccountRoute().push<void>(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Account'),
      ),
      body: BlocProvider<AccountsCubit>(
        create: (_) => getIt<AccountsCubit>(),
        child: LoadView<AccountsCubit, List<AccountBalance>>(
          builder: (context, items) {
            if (items.isEmpty) return const _NoAccounts();
            final hidden = items.where((item) => !item.account.isActive);
            final visible = items.where((item) => item.account.isActive);

            return PageList(
              hasFab: true,
              children: [
                for (final MapEntry(key: currency, value: total)
                    in items.totalsByCurrency.entries)
                  SummaryCard(
                    label: 'Total balance',
                    value: context.money(total, currencyCode: currency),
                  ),
                if (visible.isNotEmpty)
                  CardGroup(
                    children: [
                      for (final item in visible) _AccountTile(item: item),
                    ],
                  ),
                if (hidden.isNotEmpty)
                  CardGroup(
                    title: 'Hidden accounts',
                    subtitle: 'Not counted in the total balance',
                    children: [
                      for (final item in hidden) _AccountTile(item: item),
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _AccountTile extends StatelessWidget {
  const _AccountTile({required this.item});

  final AccountBalance item;

  @override
  Widget build(BuildContext context) {
    final (:account, :balanceMinor) = item;

    return EntryTile(
      icon: account.type.icon,
      title: account.name,
      subtitle: account.subtitle,
      value: context.money(balanceMinor, currencyCode: account.currencyCode),
      valueColor: balanceMinor < 0 ? context.colors.error : null,
      onTap: () => AccountDetailsRoute(id: account.id).push<void>(context),
    );
  }
}

class _NoAccounts extends StatelessWidget {
  const _NoAccounts();

  @override
  Widget build(BuildContext context) {
    void add(AccountType type) =>
        AddAccountRoute(type: type).push<void>(context);

    return PageList(
      hasFab: true,
      children: [
        const EmptyView(
          icon: Icons.account_balance_wallet_outlined,
          title: 'No accounts yet',
          message: 'Start with the cash you carry or a bank account.',
        ),
        CardGroup(
          children: [
            for (final (type, title) in const [
              (AccountType.cash, 'Add cash'),
              (AccountType.bank, 'Add bank account'),
            ])
              EntryTile(icon: type.icon, title: title, onTap: () => add(type)),
          ],
        ),
      ],
    );
  }
}

import 'package:finanace_tracker/features/family/presentation/family_labels.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/features/debts/presentation/debt_tile.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/widgets/inputs/search_field.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/accounts/domain/usecases/get_account_balances.dart';
import 'package:finanace_tracker/features/accounts/presentation/account_labels.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/categories/presentation/category_style.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/presentation/schedule_labels.dart';
import 'package:finanace_tracker/features/search/domain/search_everything.dart';
import 'package:finanace_tracker/features/search/presentation/bloc/search_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/filter_chips.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/presentation/bloc/transaction_list_cubit.dart';
import 'package:finanace_tracker/features/transactions/presentation/transaction_history.dart';
import 'package:finanace_tracker/features/transactions/presentation/transaction_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum _Scope {
  all('All'),
  transactions('Transactions'),
  categories('Categories'),
  accounts('Accounts'),
  schedules('Schedules'),
  debts('Borrowed money'),
  members('Family members');

  _Scope(this.label);

  final String label;
}

/// Searches transactions, categories, accounts, schedules, borrowed money and
/// family members.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  _Scope _scope = _Scope.all;

  void _show(_Scope scope) => setState(() => _scope = scope);

  @override
  Widget build(BuildContext context) {
    return BlocProvider<SearchCubit>(
      create: (_) => getIt<SearchCubit>(),
      child: Builder(
        builder: (context) => AppPage(
          title: 'Search',
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.md,
                  AppSpacing.md,
                  0,
                ),
                child: SearchField(
                  hintText: 'Search everything',
                  onSearch: context.read<SearchCubit>().search,
                ),
              ),
              FilterChips<_Scope>(
                options: [
                  for (final scope in _Scope.values) (scope, scope.label),
                ],
                selected: _scope,
                onSelected: _show,
              ),
              Expanded(
                child: LoadView<SearchCubit, SearchResults>(
                  builder: (_, results) => _Results(
                    // Starts at the top again for another search.
                    key: ValueKey((results.query, _scope)),
                    results: results,
                    scope: _scope,
                    onShow: _show,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({
    required this.results,
    required this.scope,
    required this.onShow,
    super.key,
  });

  /// How many of each kind are shown together.
  static const _previewCount = 5;

  final SearchResults results;
  final _Scope scope;
  final ValueChanged<_Scope> onShow;

  @override
  Widget build(BuildContext context) {
    if (results.query.isEmpty) {
      return const SingleChildScrollView(
        child: EmptyView(
          icon: Icons.search_rounded,
          title: 'Find anything',
          message:
              'Transactions, accounts, schedules, borrowed money and family.',
        ),
      );
    }
    final noResults = SingleChildScrollView(
      child: EmptyView(
        icon: Icons.search_off_rounded,
        title: 'No results',
        message: scope == _Scope.all
            ? 'Nothing matches “${results.query}”.'
            : 'Nothing in ${scope.label.toLowerCase()} matches '
                  '“${results.query}”.',
      ),
    );

    if (scope == _Scope.transactions) {
      return results.transactions.isEmpty
          ? noResults
          : _AllTransactions(query: results.query);
    }

    final groups = <(_Scope, List<Widget>)>[
      (
        _Scope.accounts,
        [for (final item in results.accounts) _AccountTile(item: item)],
      ),
      (
        _Scope.categories,
        [for (final item in results.categories) _CategoryTile(category: item)],
      ),
      (
        _Scope.schedules,
        [for (final item in results.schedules) _ScheduleTile(match: item)],
      ),
      (_Scope.debts, [for (final item in results.debts) DebtTile(debt: item)]),
      (
        _Scope.members,
        [for (final item in results.members) _MemberTile(member: item)],
      ),
      (
        _Scope.transactions,
        [for (final item in results.transactions) TransactionTile(entry: item)],
      ),
    ];
    final shown = [
      for (final (group, tiles) in groups)
        if (tiles.isNotEmpty && (scope == _Scope.all || scope == group))
          (group, tiles),
    ];
    if (shown.isEmpty) return noResults;

    return PageList(
      children: [
        for (final (group, tiles) in shown)
          if (scope == _Scope.all)
            CardGroup(
              title: group.label,
              actionText: tiles.length > _previewCount ? 'See all' : null,
              onAction: tiles.length > _previewCount
                  ? () => onShow(group)
                  : null,
              children: tiles.take(_previewCount).toList(),
            )
          else
            CardGroup(children: tiles),
      ],
    );
  }
}

/// Every matching transaction by day. Loads more while scrolling.
class _AllTransactions extends StatelessWidget {
  const _AllTransactions({required this.query});

  final String query;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<TransactionListCubit>(
      create: (_) =>
          getIt<TransactionListCubit>()
            ..setFilter(TransactionFilter(searchText: query)),
      child: LoadView<TransactionListCubit, TransactionList>(
        builder: (_, list) => TransactionHistory(entries: list.entries),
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
      subtitle: [account.subtitle, if (!account.isActive) 'Hidden'].join(' • '),
      value: context.money(balanceMinor, currencyCode: account.currencyCode),
      valueColor: balanceMinor < 0 ? context.colors.error : null,
      onTap: () => AccountDetailsRoute(id: account.id).push<void>(context),
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.member});

  final FamilyMember member;

  @override
  Widget build(BuildContext context) {
    return EntryTile(
      icon: member.relation.icon,
      title: member.name,
      subtitle: [
        member.relation.label,
        if (!member.isActive) 'Hidden',
      ].join(' • '),
      onTap: () => MemberDetailsRoute(id: member.id).push<void>(context),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({required this.category});

  final TransactionCategory category;

  @override
  Widget build(BuildContext context) {
    return EntryTile(
      icon: iconForKey(category.icon),
      iconColor: categoryColor(category.color),
      title: category.name,
      subtitle: [
        category.type.label,
        if (!category.isActive) 'Hidden',
      ].join(' • '),
      onTap: () => EditCategoryRoute(id: category.id).push<void>(context),
    );
  }
}

class _ScheduleTile extends StatelessWidget {
  const _ScheduleTile({required this.match});

  final ScheduleMatch match;

  void _open(BuildContext context) {
    final schedule = match.schedule;
    if (schedule.type == ScheduleType.income) {
      // The app creates every income schedule together with its source.
      final sourceId = schedule.incomeSourceId;
      if (sourceId == null) {
        const SalaryScheduleRoute().push<void>(context);
      } else {
        IncomeSourceDetailsRoute(id: sourceId).push<void>(context);
      }
    } else if (schedule.category == ScheduleCategory.emi) {
      EmiDetailsRoute(id: schedule.id).push<void>(context);
    } else {
      RecurringExpenseDetailsRoute(id: schedule.id).push<void>(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final (:schedule, :account, :category) = match;

    return EntryTile(
      icon: iconForKey(
        category?.icon ?? scheduleIconKey(schedule.type, schedule.category),
      ),
      iconColor: switch (category) {
        final category? => categoryColor(category.color),
        null => null,
      },
      title: schedule.name,
      subtitle: [
        schedule.repeats,
        account.name,
        if (!schedule.isActive) 'Stopped',
      ].join(' • '),
      value: context.money(
        schedule.amountMinor,
        currencyCode: account.currencyCode,
      ),
      onTap: () => _open(context),
    );
  }
}

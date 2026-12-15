import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/features/family/presentation/bloc/family_cubit.dart';
import 'package:finanace_tracker/features/family/presentation/family_labels.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Who earned and spent how much in a month, and the list of members.
class FamilyScreen extends StatelessWidget {
  const FamilyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Family members',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => const AddMemberRoute().push<void>(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Member'),
      ),
      body: BlocProvider<FamilyCubit>(
        create: (_) => getIt<FamilyCubit>(),
        child: LoadView<FamilyCubit, FamilyMonth>(
          builder: (_, data) => data.people.length == 1
              ? const SingleChildScrollView(
                  child: EmptyView(
                    icon: Icons.people_outline_rounded,
                    title: 'No family members yet',
                    message:
                        'Add your mom, dad, brother or sister. Then choose '
                        'who each income or expense belongs to.',
                  ),
                )
              : _Family(data: data),
        ),
      ),
    );
  }
}

class _Family extends StatelessWidget {
  const _Family({required this.data});

  final FamilyMonth data;

  @override
  Widget build(BuildContext context) {
    int total(int Function(MemberTotals person) amountOf) =>
        data.people.fold(0, (sum, person) => sum + amountOf(person));
    String money(int amount) =>
        context.money(amount, currencyCode: data.currencyCode);

    final shown = [
      for (final person in data.people)
        if (person.member?.isActive ?? true) person,
    ];
    final hidden = [
      for (final person in data.people)
        if (person.member case final member? when !member.isActive) person,
    ];

    return PageList(
      hasFab: true,
      children: [
        _MonthPicker(month: data.month),
        SummaryCard(
          label: 'Family savings',
          value: money(total((person) => person.netMinor)),
          stats: [
            ('Income', money(total((person) => person.incomeMinor))),
            ('Expenses', money(total((person) => person.expenseMinor))),
          ],
        ),
        CardGroup(
          title: 'Members',
          children: [
            for (final person in shown)
              _PersonTile(person: person, currencyCode: data.currencyCode),
          ],
        ),
        if (hidden.isNotEmpty)
          CardGroup(
            title: 'Hidden',
            children: [
              for (final person in hidden)
                _PersonTile(person: person, currencyCode: data.currencyCode),
            ],
          ),
      ],
    );
  }
}

class _MonthPicker extends StatelessWidget {
  const _MonthPicker({required this.month});

  final CalendarDate month;

  @override
  Widget build(BuildContext context) {
    final today = CalendarDate.today();
    final isCurrent = month.year == today.year && month.month == today.month;
    final cubit = context.read<FamilyCubit>();

    return Row(
      children: [
        IconButton(
          tooltip: 'Previous month',
          icon: const Icon(Icons.chevron_left_rounded),
          onPressed: () => cubit.moveMonth(-1),
        ),
        Expanded(
          child: Text(
            Formatters.formatMonth(month.toDateTime()),
            textAlign: TextAlign.center,
            style: context.text.titleMedium,
          ),
        ),
        IconButton(
          tooltip: 'Next month',
          icon: const Icon(Icons.chevron_right_rounded),
          onPressed: isCurrent ? null : () => cubit.moveMonth(1),
        ),
      ],
    );
  }
}

class _PersonTile extends StatelessWidget {
  const _PersonTile({required this.person, required this.currencyCode});

  final MemberTotals person;
  final String currencyCode;

  @override
  Widget build(BuildContext context) {
    String money(int amount) =>
        context.money(amount, currencyCode: currencyCode);
    final member = person.member;
    final relation = member?.relation.label;

    return EntryTile(
      icon: member?.relation.icon ?? Icons.account_circle_outlined,
      title: relation == null || relation == person.name
          ? person.name
          : '${person.name} ($relation)',
      subtitle: person.isEmpty
          ? 'Nothing in this month'
          : 'Income ${money(person.incomeMinor)}\n'
                'Expenses ${money(person.expenseMinor)}',
      value: person.isEmpty ? null : money(person.netMinor),
      valueColor: person.netMinor < 0
          ? context.colors.error
          : context.semanticColors.success,
      onTap: () => MemberDetailsRoute(id: person.id).push<void>(context),
    );
  }
}

import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/router/navigation_extensions.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/core/widgets/feedback/app_dialogs.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/features/family/presentation/bloc/member_details_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/money_extension.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/presentation/bloc/transaction_list_cubit.dart';
import 'package:finanace_tracker/features/transactions/presentation/transaction_history.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// This month's figures and the whole history of one person: a member, or the
/// user with the id [selfMemberId].
class MemberDetailsScreen extends StatelessWidget {
  const MemberDetailsScreen({required this.memberId, super.key});

  final String memberId;

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<MemberDetailsCubit>(
          create: (_) => getIt<MemberDetailsCubit>(param1: memberId),
        ),
        BlocProvider<TransactionListCubit>(
          create: (_) =>
              getIt<TransactionListCubit>()
                ..setFilter(TransactionFilter(memberId: memberId)),
        ),
      ],
      child: Builder(
        builder: (context) {
          final details = context
              .watch<MemberDetailsCubit>()
              .state
              ?.getOrNull();
          final member = details?.totals.member;

          return AppPage(
            title: details?.totals.name ?? 'Family member',
            actions: [
              if (details != null && member != null) ...[
                IconButton(
                  tooltip: 'Edit',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: () =>
                      EditMemberRoute(id: memberId).push<void>(context),
                ),
                _Menu(member: member, isInUse: details.isInUse),
              ],
            ],
            body: LoadView<MemberDetailsCubit, MemberDetails>(
              builder: (_, details) =>
                  LoadView<TransactionListCubit, TransactionList>(
                    builder: (_, list) => TransactionHistory(
                      entries: list.entries,
                      header: [
                        _Totals(details: details),
                        if (list.entries.isEmpty)
                          EmptyView(
                            icon: Icons.receipt_long_outlined,
                            title: 'No transactions yet',
                            message:
                                'Choose ${details.totals.name} when you add '
                                'income or an expense.',
                          ),
                      ],
                    ),
                  ),
            ),
          );
        },
      ),
    );
  }
}

class _Totals extends StatelessWidget {
  const _Totals({required this.details});

  final MemberDetails details;

  @override
  Widget build(BuildContext context) {
    final totals = details.totals;
    String money(int amount) =>
        context.money(amount, currencyCode: details.currencyCode);
    final isHidden = !(totals.member?.isActive ?? true);

    return SummaryCard(
      label:
          '${Formatters.formatMonth(details.today.toDateTime())}: savings'
          '${isHidden ? ' (hidden)' : ''}',
      value: money(totals.netMinor),
      stats: [
        ('Income', money(totals.incomeMinor)),
        ('Expenses', money(totals.expenseMinor)),
      ],
    );
  }
}

/// Hide or show, and delete if nothing belongs to the member.
class _Menu extends StatelessWidget {
  const _Menu({required this.member, required this.isInUse});

  final FamilyMember member;
  final bool isInUse;

  Future<void> _setHidden(
    BuildContext context, {
    required bool isHidden,
  }) async {
    final cubit = context.read<MemberDetailsCubit>();
    if (isHidden) {
      final confirmed = await AppDialogs.showConfirmDialog(
        context: context,
        title: 'Hide ${member.name}?',
        message:
            'You can no longer choose this member for new records. Their '
            'history stays, and you can show them again.',
        confirmText: 'Hide',
      );
      if (!confirmed) return;
    }
    switch (await cubit.setHidden(isHidden: isHidden)) {
      case Success():
        MessengerService.showSuccess(
          isHidden ? 'Member hidden' : 'Member shown again',
        );
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  Future<void> _delete(BuildContext context) async {
    final confirmed = await AppDialogs.showConfirmDialog(
      context: context,
      title: 'Delete ${member.name}?',
      message: 'This cannot be undone.',
      confirmText: 'Delete',
      isDestructive: true,
    );
    if (!confirmed || !context.mounted) return;

    switch (await context.read<MemberDetailsCubit>().delete()) {
      case Success():
        if (context.mounted) context.popOrFallback();
        MessengerService.showSuccess('Member deleted');
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<VoidCallback>(
      tooltip: 'More',
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: () => _setHidden(context, isHidden: member.isActive),
          child: Text(member.isActive ? 'Hide member' : 'Show member'),
        ),
        if (!isInUse)
          PopupMenuItem(
            value: () => _delete(context),
            child: const Text('Delete member'),
          ),
      ],
    );
  }
}

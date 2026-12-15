import 'package:finanace_tracker/features/shared/presentation/date_extension.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/presentation/bloc/transaction_list_cubit.dart';
import 'package:finanace_tracker/features/transactions/presentation/transaction_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Transactions grouped by day. Loads more when scrolled near the end.
class TransactionHistory extends StatelessWidget {
  const TransactionHistory({
    required this.entries,
    super.key,
    this.header = const [],
    this.accountId,
    this.hasFab = false,
  });

  /// Newest first.
  final List<TransactionEntry> entries;

  /// Scrolls along, above the first day.
  final List<Widget> header;

  /// Set when showing the history of one account.
  final String? accountId;
  final bool hasFab;

  static String _dayLabel(BuildContext context, CalendarDate day) {
    final today = CalendarDate.today();
    if (day == today) return 'Today';
    if (day == today.addDays(-1)) return 'Yesterday';
    return context.date(day.toDateTime());
  }

  @override
  Widget build(BuildContext context) {
    final days = <CalendarDate, List<TransactionEntry>>{};
    for (final entry in entries) {
      days.putIfAbsent(entry.transaction.date, () => []).add(entry);
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.axis == Axis.vertical &&
            notification.metrics.extentAfter < 600) {
          context.read<TransactionListCubit>().loadMore();
        }
        return false;
      },
      child: PageList(
        hasFab: hasFab,
        children: [
          ...header,
          for (final MapEntry(key: day, value: items) in days.entries)
            CardGroup(
              title: _dayLabel(context, day),
              children: [
                for (final item in items)
                  TransactionTile(
                    entry: item,
                    showDate: false,
                    accountId: accountId,
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

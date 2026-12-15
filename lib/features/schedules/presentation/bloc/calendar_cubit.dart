import 'dart:async';

import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:finanace_tracker/features/transactions/domain/entities/finance_transaction.dart';
import 'package:finanace_tracker/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:injectable/injectable.dart';

/// What a day on the calendar can have.
enum CalendarMark { transaction, income, emi, recurring }

/// Everything on one day of the calendar.
class CalendarDay {
  final List<DuePayment> payments = [];
  final List<TransactionEntry> transactions = [];

  Set<CalendarMark> get marks => {
    if (transactions.isNotEmpty) CalendarMark.transaction,
    for (final payment in payments)
      if (payment.type == ScheduleType.income)
        CalendarMark.income
      else if (payment.category == ScheduleCategory.emi)
        CalendarMark.emi
      else
        CalendarMark.recurring,
  };
}

/// [month] is its first day. [days] has only the days with something on them.
typedef CalendarMonth = ({
  CalendarDate month,
  Map<CalendarDate, CalendarDay> days,
});

/// Transactions, expected income and unpaid expenses of one month.
///
/// A confirmed payment is a transaction, so it appears once: on the day that
/// the money moved.
@injectable
class CalendarCubit extends LoadCubit<CalendarMonth> {
  CalendarCubit(this._schedules, this._transactions)
    : super(_transactions.changes);

  /// More than a month can hold: the calendar needs all of it at once.
  static const _wholeMonth = PageRequest(limit: 100000);

  final RecurringScheduleRepository _schedules;
  final TransactionRepository _transactions;
  late CalendarDate _month = _monthOf(CalendarDate.today());

  static CalendarDate _monthOf(CalendarDate date) =>
      CalendarDate(date.year, date.month, 1);

  @override
  Future<Result<CalendarMonth>> fetch() async {
    final month = _month;
    final lastDay = CalendarDate(month.year, month.month + 1, 0);
    final payments = await _schedules.getDuePayments(
      from: month,
      through: lastDay,
      page: _wholeMonth,
    );
    final transactions = await _transactions.getTransactions(
      filter: TransactionFilter(from: month, to: lastDay),
      page: _wholeMonth,
    );

    switch ((payments, transactions)) {
      case (FailureResult(:final failure), _) ||
          (_, FailureResult(:final failure)):
        return Result.failure(failure);
      case (Success(data: final payments), Success(data: final transactions)):
        final days = <CalendarDate, CalendarDay>{};
        CalendarDay on(CalendarDate date) =>
            days.putIfAbsent(date, CalendarDay.new);
        for (final payment in payments) {
          on(payment.occurrence.scheduledDate).payments.add(payment);
        }
        for (final entry in transactions) {
          on(entry.transaction.date).transactions.add(entry);
        }
        return Result.success((month: month, days: days));
    }
  }

  void moveMonth(int by) {
    _month = CalendarDate(_month.year, _month.month + by, 1);
    unawaited(load());
  }
}

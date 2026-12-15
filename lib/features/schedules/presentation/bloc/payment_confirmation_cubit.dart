import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

typedef ExpectedPayment = ({
  ScheduledOccurrence occurrence,
  RecurringSchedule schedule,
  List<Account> accounts,
});

@injectable
class PaymentConfirmationCubit extends LoadCubit<ExpectedPayment> {
  PaymentConfirmationCubit(
    this._schedules,
    this._accounts,
    @factoryParam this._id,
  ) : super(_accounts.changes);

  final RecurringScheduleRepository _schedules;
  final AccountRepository _accounts;
  final String _id;

  @override
  Future<Result<ExpectedPayment>> fetch() async {
    final found = await _schedules.getOccurrence(_id);
    if (found case FailureResult(:final failure)) {
      return Result.failure(failure);
    }
    final occurrence = (found as Success<ScheduledOccurrence>).data;
    final schedule = await _schedules.getSchedule(occurrence.scheduleId);
    final accounts = await _accounts.getAccounts(includeInactive: true);

    return switch ((schedule, accounts)) {
      (Success(data: final schedule), Success(data: final accounts)) =>
        Result.success((
          occurrence: occurrence,
          schedule: schedule,
          accounts: [
            for (final account in accounts)
              if (account.isActive || account.id == schedule.accountId) account,
          ],
        )),
      (FailureResult(:final failure), _) ||
      (_, FailureResult(:final failure)) => Result.failure(failure),
    };
  }

  /// Records the income or expense. Until this is called, it is only expected.
  Future<Result<ScheduledOccurrence>> confirm({
    required int amountMinor,
    required CalendarDate date,
    required String accountId,
    required String note,
  }) => finish(
    () => _schedules.confirmOccurrence(
      _id,
      actualAmountMinor: amountMinor,
      date: date,
      accountId: accountId,
      notes: note,
    ),
  );

  Future<Result<ScheduledOccurrence>> skip() =>
      finish(() => _schedules.skipOccurrence(_id));

  /// Also works after the page has closed.
  Future<Result<ScheduledOccurrence>> undoSkip() =>
      _schedules.reopenOccurrence(_id);
}

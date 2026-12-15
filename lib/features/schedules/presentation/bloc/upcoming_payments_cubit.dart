import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/core/utils/page_request.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/scheduled_occurrence.dart';
import 'package:finanace_tracker/features/schedules/domain/repositories/recurring_schedule_repository.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

typedef UpcomingPayments = ({
  CalendarDate today,
  List<DuePayment> payments,

  /// Whether payment reminders are switched on in the app preferences.
  bool hasReminders,
});

/// Every payment is in exactly one group.
extension UpcomingPaymentGroups on UpcomingPayments {
  bool _isOverdue(DuePayment payment) =>
      payment.occurrence.status == OccurrenceStatus.overdue;

  bool _isSoon(DuePayment payment) =>
      payment.occurrence.scheduledDate <=
      today.addDays(UpcomingPaymentsCubit.pendingDays);

  List<DuePayment> get overdue => payments.where(_isOverdue).toList();

  /// Due today or in the next days.
  List<DuePayment> get pending =>
      payments.where((item) => !_isOverdue(item) && _isSoon(item)).toList();

  List<DuePayment> get upcoming =>
      payments.where((item) => !_isOverdue(item) && !_isSoon(item)).toList();
}

/// Unpaid EMIs and recurring expenses of the next [daysAhead] days, with
/// everything overdue. Soonest first.
@injectable
class UpcomingPaymentsCubit extends LoadCubit<UpcomingPayments> {
  UpcomingPaymentsCubit(this._repository, this._settings)
    : super(_repository.changes);

  static const daysAhead = 30;

  /// Payments due within this many days are pending, later ones upcoming.
  static const pendingDays = 7;

  final RecurringScheduleRepository _repository;
  final SettingsRepository _settings;

  @override
  Future<Result<UpcomingPayments>> fetch() async {
    final today = CalendarDate.today();
    final payments = await _repository.getDuePayments(
      type: ScheduleType.expense,
      through: today.addDays(daysAhead),
      page: const PageRequest(limit: 500),
    );
    final settings = await _settings.getSettings();
    return switch ((payments, settings)) {
      (Success(data: final payments), Success(data: final settings)) =>
        Result.success((
          today: today,
          payments: payments,
          hasReminders: settings.reminders.payments,
        )),
      (FailureResult(:final failure), _) ||
      (_, FailureResult(:final failure)) => Result.failure(failure),
    };
  }
}

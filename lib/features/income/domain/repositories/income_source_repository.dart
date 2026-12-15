import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';

/// Where income comes from, and when it is expected. The income itself is
/// stored as transactions.
abstract interface class IncomeSourceRepository {
  /// Emits when stored data may have changed, so that screens can reload.
  Stream<void> get changes;

  /// Saves a source. With a [schedule], which needs an amount and an account,
  /// the expected payments are created automatically. They count as income only
  /// after the user confirms them.
  Future<Result<IncomeSource>> createSource(
    IncomeSourceDraft draft, {
    IncomeScheduleDraft? schedule,
  });

  /// Updates a source and its schedule. Without a [schedule] it stops
  /// repeating; confirmed income stays.
  Future<Result<IncomeSource>> updateSource(
    String id,
    IncomeSourceDraft draft, {
    IncomeScheduleDraft? schedule,
  });

  /// Hiding a source also stops its schedule. Showing it again does not start
  /// the schedule.
  Future<Result<void>> setSourceActive(String id, {required bool isActive});

  /// Deletes a source and its schedule, if no income was ever recorded for it.
  /// Others must be deactivated.
  Future<Result<void>> deleteSource(String id);

  Future<Result<IncomeSource>> getSource(String id);

  /// Sorted by name.
  Future<Result<List<IncomeSource>>> getSources({bool includeInactive = false});

  Future<Result<IncomePlan>> getPlan(String id);

  /// Sorted by name.
  Future<Result<List<IncomePlan>>> getPlans({bool includeInactive = false});
}

import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/features/schedules/data/models/recurring_schedule_model.dart';
import 'package:finanace_tracker/features/schedules/domain/entities/recurring_schedule.dart';
import 'package:injectable/injectable.dart';

@lazySingleton
class RecurringScheduleLocalDataSource
    extends LocalDataSource<RecurringSchedule> {
  const RecurringScheduleLocalDataSource() : super(Tables.recurringSchedules);

  @override
  RecurringSchedule fromRow(Row row) => RecurringScheduleModel.fromRow(row);
}

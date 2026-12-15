import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/features/settings/presentation/bloc/preferences_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Dates in the format that the user chose. Call these only inside `build`.
extension DateContextExtension on BuildContext {
  /// Empty for `null`.
  String date(DateTime? date) => Formatters.formatDate(
    date,
    format: watch<PreferencesCubit>().state.dateFormat,
  );

  String dateTime(DateTime? date) => Formatters.formatDateTime(
    date,
    format: watch<PreferencesCubit>().state.dateFormat,
  );
}

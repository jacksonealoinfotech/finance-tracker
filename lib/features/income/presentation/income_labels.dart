import 'package:finanace_tracker/features/income/domain/entities/income_source.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:flutter/widgets.dart';

extension IncomeSourceTypeLabels on IncomeSourceType {
  String get label => switch (this) {
    IncomeSourceType.salary => 'Salary',
    IncomeSourceType.project => 'Project',
    IncomeSourceType.freelance => 'Freelance',
    IncomeSourceType.business => 'Business',
    IncomeSourceType.other => 'Other income',
  };

  IconData get icon => iconForKey(switch (this) {
    IncomeSourceType.salary => 'salary',
    IncomeSourceType.project => 'project',
    IncomeSourceType.freelance => 'freelance',
    IncomeSourceType.business => 'business',
    IncomeSourceType.other => 'cash',
  });
}

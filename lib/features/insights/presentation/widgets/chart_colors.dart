import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:flutter/material.dart';

/// Income and expense chart colours. Both pairs were checked for contrast and
/// colour-blind separation on the card background of each theme.
extension ChartColors on BuildContext {
  Color get incomeChartColor =>
      isDark ? const Color(0xFF4C8DE0) : const Color(0xFF1E56A0);

  Color get expenseChartColor =>
      isDark ? const Color(0xFFD9772B) : const Color(0xFFC4620A);
}

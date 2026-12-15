import 'package:finanace_tracker/features/schedules/presentation/schedule_labels.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:flutter/material.dart';

/// When to remind the user of a payment.
class ReminderField extends StatelessWidget {
  const ReminderField({
    required this.daysBefore,
    required this.onChanged,
    super.key,
  });

  static const _off = 'off';
  static const _days = [0, 1, 2, 3, 7];

  /// `null` for no reminder.
  final int? daysBefore;
  final ValueChanged<int?> onChanged;

  @override
  Widget build(BuildContext context) {
    final days = daysBefore;

    return ChoiceField(
      label: 'Remind me',
      icon: Icons.notifications_active_outlined,
      initialValue: days?.toString() ?? _off,
      options: [
        _off,
        for (final option in _days) '$option',
        if (days != null && !_days.contains(days)) '$days',
      ],
      labelOf: (option) => reminderLabel(int.tryParse(option)),
      onChanged: (option) => onChanged(int.tryParse(option!)),
    );
  }
}

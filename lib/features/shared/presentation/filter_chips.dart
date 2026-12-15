import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:flutter/material.dart';

/// One row of choices above a list. Scrolls sideways when it does not fit.
class FilterChips<T> extends StatelessWidget {
  const FilterChips({
    required this.options,
    required this.selected,
    required this.onSelected,
    super.key,
  });

  final List<(T value, String label)> options;
  final T selected;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.xs,
        AppSpacing.md,
        0,
      ),
      child: Row(
        spacing: AppSpacing.xs,
        children: [
          for (final (value, label) in options)
            ChoiceChip(
              label: Text(label),
              selected: value == selected,
              onSelected: (_) => onSelected(value),
            ),
        ],
      ),
    );
  }
}

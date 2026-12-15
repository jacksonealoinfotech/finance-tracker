import 'package:finanace_tracker/core/responsive/app_insets.dart';
import 'package:finanace_tracker/core/responsive/app_radius.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:flutter/material.dart';

/// A label and its value above a bar.
class BarRow extends StatelessWidget {
  const BarRow({
    required this.label,
    required this.value,
    required this.fraction,
    required this.color,
    super.key,
    this.icon,
    this.caption,
  });

  final String label;
  final String value;

  /// Length of the bar, from 0 to 1.
  final double fraction;
  final Color color;
  final IconData? icon;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return MergeSemantics(
      child: Padding(
        padding: AppInsets.allMd,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon case final icon?) ...[Icon(icon, size: 20), Gap.h12],
                Expanded(child: Text(label, style: context.text.bodyLarge)),
                Gap.h8,
                Text(value, style: context.text.titleSmall),
              ],
            ),
            Gap.v8,
            // The text above already says the same.
            ExcludeSemantics(
              child: LinearProgressIndicator(
                value: fraction.clamp(0, 1),
                minHeight: 8,
                borderRadius: AppRadius.borderXs,
                color: color,
                backgroundColor: context.colors.surfaceContainerHighest,
              ),
            ),
            if (caption case final caption?) ...[
              Gap.v8,
              Text(caption, style: context.text.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}

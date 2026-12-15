import 'package:finanace_tracker/core/widgets/glass/glass.dart';
import 'package:finanace_tracker/core/widgets/animations/animated_values.dart';
import 'package:finanace_tracker/core/widgets/animations/press_scale.dart';
import 'package:finanace_tracker/core/responsive/app_insets.dart';
import 'package:finanace_tracker/core/responsive/app_radius.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/widgets/display/common_components.dart';
import 'package:flutter/material.dart';

/// Headline card with one large amount and optional smaller figures below.
class SummaryCard extends StatelessWidget {
  const SummaryCard({
    required this.label,
    required this.value,
    super.key,
    this.statsTitle,
    this.stats = const [],
  });

  final String label;
  final String value;

  /// What the [stats] are about, e.g. a month.
  final String? statsTitle;
  final List<(String label, String value)> stats;

  @override
  Widget build(BuildContext context) {
    final foreground = context.gradients.onGradient;

    Widget figure(String label, String value, TextStyle? style) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: context.text.bodyMedium?.copyWith(
            color: foreground.withValues(alpha: 0.85),
          ),
        ),
        Gap.v4,
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: AnimatedText(
            value,
            style: style?.copyWith(
              color: foreground,
              fontWeight: FontWeight.bold,
              // Digits of equal width, so that changes do not jump.
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );

    return GradientPanel(
      borderRadius: AppRadius.borderXl,
      child: Padding(
        padding: AppInsets.allLg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            figure(label, value, context.text.headlineLarge),
            if (stats.isNotEmpty) ...[
              Gap.v24,
              if (statsTitle case final title?) ...[
                Text(
                  title,
                  style: context.text.labelLarge?.copyWith(color: foreground),
                ),
                Gap.v8,
              ],
              DecoratedBox(
                decoration: BoxDecoration(
                  color: foreground.withValues(alpha: 0.12),
                  borderRadius: AppRadius.borderLg,
                  border: Border.all(color: foreground.withValues(alpha: 0.18)),
                ),
                child: Padding(
                  padding: AppInsets.allSm,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final (index, stat) in stats.indexed) ...[
                        if (index > 0) Gap.h12,
                        Expanded(
                          child: figure(
                            stat.$1,
                            stat.$2,
                            context.text.titleMedium,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A titled card that groups rows, e.g. [EntryTile]s.
class CardGroup extends StatelessWidget {
  const CardGroup({
    required this.children,
    super.key,
    this.title,
    this.subtitle,
    this.actionText,
    this.onAction,
  });

  final String? title;
  final String? subtitle;
  final String? actionText;
  final VoidCallback? onAction;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          SectionHeader(
            title: title!,
            subtitle: subtitle,
            actionText: actionText,
            onAction: onAction,
          ),
        GlassCard(
          child: Column(
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) const Divider(),
                child,
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Icon on a rounded square, on [color] or else the colour of the theme.
class IconAvatar extends StatelessWidget {
  const IconAvatar({required this.icon, super.key, this.color, this.radius});

  final IconData? icon;
  final Color? color;
  final double? radius;

  @override
  Widget build(BuildContext context) {
    final radius = this.radius ?? 20;

    return Container(
      width: radius * 2,
      height: radius * 2,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color ?? context.colors.primaryContainer,
        borderRadius: BorderRadius.circular(radius * 0.7),
      ),
      child: icon == null
          ? null
          : Icon(
              icon,
              size: radius * 1.1,
              color: switch (color) {
                null => context.colors.onPrimaryContainer,
                final color => switch (ThemeData.estimateBrightnessForColor(
                  color,
                )) {
                  Brightness.dark => Colors.white,
                  Brightness.light => Colors.black87,
                },
              },
            ),
    );
  }
}

/// List row with an icon, two lines of text and an optional amount.
/// Shows an arrow when it opens something and has no [value].
class EntryTile extends StatelessWidget {
  const EntryTile({
    required this.icon,
    required this.title,
    super.key,
    this.iconColor,
    this.subtitle,
    this.value,
    this.valueColor,
    this.onTap,
  });

  final IconData icon;

  /// Fills the shape behind the icon, e.g. with the colour of a category.
  final Color? iconColor;
  final String title;
  final String? subtitle;
  final String? value;
  final Color? valueColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: IconAvatar(icon: icon, color: iconColor),
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: value != null
          ? Text(
              value!,
              style: context.text.titleSmall?.copyWith(color: valueColor),
            )
          : onTap == null
          ? null
          : const Icon(Icons.chevron_right_rounded),
      onTap: onTap,
    );
  }
}

/// Label and value pairs, for details screens.
class DetailCard extends StatelessWidget {
  const DetailCard({required this.rows, super.key});

  final List<(String label, String value)> rows;

  @override
  Widget build(BuildContext context) {
    return CardGroup(
      children: [
        for (final (label, value) in rows)
          Padding(
            padding: AppInsets.allMd,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: context.text.bodyMedium?.copyWith(
                    color: context.colors.outline,
                  ),
                ),
                Gap.h16,
                Expanded(
                  child: Text(
                    value,
                    textAlign: TextAlign.end,
                    style: context.text.titleSmall,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Progress towards an amount: a budget, savings goal or loan.
class ProgressCard extends StatelessWidget {
  const ProgressCard({
    required this.icon,
    required this.title,
    required this.progress,
    required this.caption,
    super.key,
    this.isWarning = false,
    this.onTap,
  });

  final IconData icon;
  final String title;

  /// From 0 to 1; larger values are shown as full.
  final double progress;
  final String caption;
  final bool isWarning;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      isEnabled: onTap != null,
      child: GlassCard(
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: AppInsets.allMd,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    IconAvatar(icon: icon, radius: 18),
                    Gap.h12,
                    Expanded(
                      child: Text(title, style: context.text.titleMedium),
                    ),
                    if (isWarning) ...[
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 20,
                        color: context.colors.error,
                      ),
                      Gap.h4,
                    ],
                    Text(
                      '${(progress * 100).round()}%',
                      style: context.text.titleSmall,
                    ),
                  ],
                ),
                Gap.v12,
                AnimatedBar(
                  value: progress,
                  color: isWarning ? context.colors.error : null,
                ),
                Gap.v8,
                Text(caption, style: context.text.bodySmall),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

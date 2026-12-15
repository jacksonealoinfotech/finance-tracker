import 'package:finanace_tracker/core/widgets/glass/glass.dart';
import 'package:finanace_tracker/core/responsive/app_radius.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/responsive/app_insets.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:flutter/material.dart';

/// Lets the user choose one of [options] from the bottom of the screen.
/// Returns `null` when they close it without choosing.
Future<T?> showChoiceSheet<T>({
  required BuildContext context,
  required String title,
  required List<T> options,
  required String Function(T option) labelOf,
  T? selected,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  // The panel brings its own handle, shape and colour.
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  elevation: 0,
  builder: (context) => GlassPanel(
    borderRadius: AppRadius.topSheet,
    color: context.glass.sheet,
    child: SafeArea(
      child: ListView(
        shrinkWrap: true,
        padding: AppInsets.vSm,
        children: [
          Center(
            child: Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: context.colors.outlineVariant,
                borderRadius: AppRadius.borderFull,
              ),
            ),
          ),
          Gap.v16,
          Padding(
            padding: AppInsets.hMd,
            child: Text(title, style: context.text.titleLarge),
          ),
          for (final option in options)
            ListTile(
              title: Text(labelOf(option)),
              selected: option == selected,
              trailing: option == selected
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.of(context).pop(option),
            ),
        ],
      ),
    ),
  ),
);

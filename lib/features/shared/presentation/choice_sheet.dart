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
  showDragHandle: true,
  builder: (context) => SafeArea(
    child: ListView(
      shrinkWrap: true,
      children: [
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
);

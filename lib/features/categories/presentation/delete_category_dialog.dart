import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/features/categories/presentation/bloc/category_form_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:flutter/material.dart';

/// The user confirmed. [moveToId] takes over the records, if there are any.
typedef DeleteCategoryChoice = ({String? moveToId});

/// Confirms deleting a category. Asks for another category when records use
/// this one. Closes with a [DeleteCategoryChoice], or `null` when cancelled.
class DeleteCategoryDialog extends StatefulWidget {
  const DeleteCategoryDialog({required this.edited, super.key});

  final EditedCategory edited;

  @override
  State<DeleteCategoryDialog> createState() => _DeleteCategoryDialogState();
}

class _DeleteCategoryDialogState extends State<DeleteCategoryDialog> {
  final _formKey = GlobalKey<FormState>();
  String? _moveToId;

  static String _count(int count, String noun) =>
      '$count $noun${count == 1 ? '' : 's'}';

  void _confirm() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.of(context).pop<DeleteCategoryChoice>((moveToId: _moveToId));
  }

  @override
  Widget build(BuildContext context) {
    final (:category, :usage, :moveTargets) = widget.edited;
    final targets = {for (final target in moveTargets) target.id: target};
    final records = [
      if (usage.transactionCount > 0)
        _count(usage.transactionCount, 'transaction'),
      if (usage.scheduleCount > 0)
        _count(usage.scheduleCount, 'scheduled payment'),
    ].join(' and ');

    return AlertDialog(
      title: Text('Delete ${category.name}?'),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              [
                if (usage.hasRecords) ...[
                  'It is used by $records.',
                  'Choose the category that they move to.',
                ],
                if (usage.budgetCount > 0) 'Its budget is deleted too.',
                'This cannot be undone.',
              ].join(' '),
            ),
            if (usage.hasRecords) ...[
              Gap.v16,
              ChoiceField(
                label: 'Move to',
                icon: Icons.drive_file_move_outline,
                options: targets.keys.toList(),
                labelOf: (id) => targets[id]!.name,
                iconOf: (id) => iconForKey(targets[id]!.icon),
                onChanged: (id) => _moveToId = id,
              ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _confirm,
          child: Text(usage.hasRecords ? 'Move and delete' : 'Delete'),
        ),
      ],
    );
  }
}

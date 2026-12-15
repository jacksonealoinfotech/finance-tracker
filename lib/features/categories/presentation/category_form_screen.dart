import 'package:finanace_tracker/core/widgets/glass/glass_dialog.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/navigation_extensions.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/categories/presentation/bloc/category_form_cubit.dart';
import 'package:finanace_tracker/features/categories/presentation/category_style.dart';
import 'package:finanace_tracker/features/categories/presentation/delete_category_dialog.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Adds a category, or edits the one with [categoryId].
class CategoryFormScreen extends StatelessWidget {
  const CategoryFormScreen({super.key, this.categoryId, this.initialType});

  final String? categoryId;

  /// The type that a new category starts with.
  final CategoryType? initialType;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CategoryFormCubit>(
      create: (_) => getIt<CategoryFormCubit>(param1: categoryId),
      child: Builder(
        builder: (context) {
          final edited = context.watch<CategoryFormCubit>().state?.getOrNull();

          return AppPage(
            title: categoryId == null ? 'Add category' : 'Edit category',
            actions: [if (edited != null) _Menu(edited: edited)],
            body: LoadView<CategoryFormCubit, EditedCategory?>(
              builder: (_, edited) => _CategoryForm(
                category: edited?.category,
                initialType: initialType ?? CategoryType.expense,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Hide or show, and delete for categories that the user added.
class _Menu extends StatelessWidget {
  const _Menu({required this.edited});

  final EditedCategory edited;

  Future<void> _setHidden(
    BuildContext context, {
    required bool isHidden,
  }) async {
    final result = await context.read<CategoryFormCubit>().setHidden(
      edited.category.id,
      isHidden: isHidden,
    );
    switch (result) {
      case Success():
        MessengerService.showSuccess(
          isHidden
              ? 'Category hidden. Its records stay.'
              : 'Category shown again',
        );
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  Future<void> _delete(BuildContext context) async {
    final choice = await showGlassDialog<DeleteCategoryChoice>(
      context: context,
      builder: (_) => DeleteCategoryDialog(edited: edited),
    );
    if (choice == null || !context.mounted) return;

    final result = await context.read<CategoryFormCubit>().delete(
      edited.category.id,
      moveToId: choice.moveToId,
    );
    switch (result) {
      case Success():
        if (context.mounted) context.popOrFallback();
        MessengerService.showSuccess('Category deleted');
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final category = edited.category;

    return PopupMenuButton<VoidCallback>(
      tooltip: 'More',
      onSelected: (action) => action(),
      itemBuilder: (_) => [
        PopupMenuItem(
          value: () => _setHidden(context, isHidden: category.isActive),
          child: Text(category.isActive ? 'Hide category' : 'Show category'),
        ),
        if (!category.isDefault)
          PopupMenuItem(
            value: () => _delete(context),
            child: const Text('Delete category'),
          ),
      ],
    );
  }
}

class _CategoryForm extends StatefulWidget {
  const _CategoryForm({required this.category, required this.initialType});

  final TransactionCategory? category;
  final CategoryType initialType;

  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm> {
  late final _name = TextEditingController(text: widget.category?.name);
  late CategoryType _type = widget.category?.type ?? widget.initialType;
  late String _iconKey = widget.category?.icon ?? 'other';
  late String _color = widget.category?.color ?? categoryColors.keys.first;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<Result<Object?>> _save() => context.read<CategoryFormCubit>().save(
    CategoryDraft(
      name: _name.text,
      type: _type,
      icon: _iconKey,
      color: _color,
      parentId: widget.category?.parentId,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final category = widget.category;

    return AppForm(
      successMessage: category == null ? 'Category added' : 'Changes saved',
      onSubmit: _save,
      children: [
        Center(
          child: IconAvatar(
            icon: iconForKey(_iconKey),
            color: categoryColor(_color),
            radius: 36,
          ),
        ),
        if (category == null)
          SegmentedButton<CategoryType>(
            showSelectedIcon: false,
            segments: [
              for (final type in const [
                CategoryType.expense,
                CategoryType.income,
              ])
                ButtonSegment(value: type, label: Text(type.label)),
            ],
            selected: {_type},
            onSelectionChanged: (value) => setState(() => _type = value.first),
          )
        else
          Text(
            [
              '${_type.label} category',
              if (category.isDefault) 'came with the app',
              if (!category.isActive) 'hidden',
            ].join(' • '),
            textAlign: TextAlign.center,
            style: context.text.bodyMedium,
          ),
        NameField(label: 'Category name', controller: _name),
        Text('Colour', style: context.text.titleMedium),
        Wrap(
          children: [
            for (final MapEntry(key: hex, value: name) in {
              ...categoryColors,
              // Keep a colour that is not one of the choices.
              if (!categoryColors.containsKey(_color)) _color: 'Other',
            }.entries)
              _ColorButton(
                name: name,
                color: categoryColor(hex),
                isSelected: hex == _color,
                onPressed: () => setState(() => _color = hex),
              ),
          ],
        ),
        Text('Icon', style: context.text.titleMedium),
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            for (final key in categoryIconKeys)
              IconButton.outlined(
                tooltip: key.replaceAll('_', ' '),
                isSelected: key == _iconKey,
                icon: Icon(iconForKey(key)),
                onPressed: () => setState(() => _iconKey = key),
              ),
          ],
        ),
      ],
    );
  }
}

class _ColorButton extends StatelessWidget {
  const _ColorButton({
    required this.name,
    required this.color,
    required this.isSelected,
    required this.onPressed,
  });

  final String name;
  final Color color;
  final bool isSelected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: isSelected,
      child: IconButton(
        tooltip: name,
        onPressed: onPressed,
        padding: const EdgeInsets.all(6),
        icon: IconAvatar(
          icon: isSelected ? Icons.check_rounded : null,
          color: color,
          radius: 18,
        ),
      ),
    );
  }
}

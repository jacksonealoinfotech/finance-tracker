import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:finanace_tracker/features/categories/presentation/bloc/categories_cubit.dart';
import 'package:finanace_tracker/features/categories/presentation/category_style.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/filter_chips.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  CategoryType _type = CategoryType.expense;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Categories',
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => AddCategoryRoute(type: _type).push<void>(context),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Category'),
      ),
      body: BlocProvider<CategoriesCubit>(
        create: (_) => getIt<CategoriesCubit>(),
        child: LoadView<CategoriesCubit, List<TransactionCategory>>(
          builder: (_, all) {
            final items = all.where((item) => item.type == _type);
            final visible = items.where((item) => item.isActive);
            final hidden = items.where((item) => !item.isActive);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FilterChips<CategoryType>(
                  options: [
                    for (final type in const [
                      CategoryType.expense,
                      CategoryType.income,
                    ])
                      (type, type.label),
                  ],
                  selected: _type,
                  onSelected: (type) => setState(() => _type = type),
                ),
                Expanded(
                  child: PageList(
                    // Starts at the top again for the other type.
                    key: ValueKey(_type),
                    hasFab: true,
                    children: [
                      if (visible.isEmpty)
                        const EmptyView(
                          icon: Icons.category_outlined,
                          title: 'No categories to choose',
                          message: 'Add one, or show a hidden one again.',
                        )
                      else
                        CardGroup(
                          children: [
                            for (final item in visible) _Tile(category: item),
                          ],
                        ),
                      if (hidden.isNotEmpty)
                        CardGroup(
                          title: 'Hidden categories',
                          subtitle: 'Cannot be chosen for new records',
                          children: [
                            for (final item in hidden) _Tile(category: item),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.category});

  final TransactionCategory category;

  @override
  Widget build(BuildContext context) {
    return EntryTile(
      icon: iconForKey(category.icon),
      iconColor: categoryColor(category.color),
      title: category.name,
      subtitle: category.isDefault ? null : 'Added by you',
      onTap: () => EditCategoryRoute(id: category.id).push<void>(context),
    );
  }
}

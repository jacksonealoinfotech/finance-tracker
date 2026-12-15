import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';
import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';

abstract final class CategoryModel {
  static TransactionCategory fromRow(Row row) => TransactionCategory(
    id: row['id']! as String,
    name: row['name']! as String,
    type: CategoryType.values.byCode(row['type']! as String),
    icon: row['icon']! as String,
    color: row['color']! as String,
    parentId: row['parent_category_id'] as String?,
    isDefault: row['is_default'] == 1,
    isActive: row['is_active'] == 1,
    createdAt: DateTime.parse(row['created_at']! as String),
    updatedAt: DateTime.parse(row['updated_at']! as String),
  );

  static Row toRow(CategoryDraft draft) => {
    'name': draft.name.trim(),
    'type': draft.type.code,
    'icon': draft.icon,
    'color': draft.color.toUpperCase(),
    'parent_category_id': draft.parentId,
  };
}

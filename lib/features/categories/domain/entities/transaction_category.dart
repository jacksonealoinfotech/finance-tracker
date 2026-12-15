import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';

enum CategoryType implements CodedEnum {
  income('income'),
  expense('expense');

  CategoryType(this.code);

  @override
  final String code;
}

/// The details of a category that the user enters.
class CategoryDraft extends Equatable {
  const CategoryDraft({
    required this.name,
    required this.type,
    required this.icon,
    required this.color,
    this.parentId,
  });

  final String name;
  final CategoryType type;

  /// Icon key, e.g. `groceries`.
  final String icon;

  /// `#RRGGBB`, in capitals.
  final String color;

  /// Set for a subcategory. The parent must have the same [type].
  final String? parentId;

  @override
  List<Object?> get props => [name, type, icon, color, parentId];
}

/// How many records use a category.
class CategoryUsage extends Equatable {
  const CategoryUsage({
    required this.transactionCount,
    required this.scheduleCount,
    required this.budgetCount,
  });

  final int transactionCount;
  final int scheduleCount;
  final int budgetCount;

  /// Whether something has to move before the category can be deleted.
  bool get hasRecords => transactionCount > 0 || scheduleCount > 0;

  @override
  List<Object?> get props => [transactionCount, scheduleCount, budgetCount];
}

/// A saved category.
class TransactionCategory extends CategoryDraft {
  const TransactionCategory({
    required this.id,
    required super.name,
    required super.type,
    required super.icon,
    required super.color,
    required super.parentId,
    required this.isDefault,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;

  /// Came with the app. It can be customised and deactivated, not deleted.
  final bool isDefault;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    ...super.props,
    id,
    isDefault,
    isActive,
    createdAt,
    updatedAt,
  ];
}

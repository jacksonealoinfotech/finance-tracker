import 'package:finanace_tracker/features/categories/domain/entities/transaction_category.dart';
import 'package:flutter/widgets.dart';

extension CategoryTypeLabel on CategoryType {
  String get label => switch (this) {
    CategoryType.income => 'Income',
    CategoryType.expense => 'Expense',
  };
}

/// Colours to choose from, as stored in `categories.color`, with a name for
/// screen readers.
const Map<String, String> categoryColors = {
  '#C62828': 'Red',
  '#D81B60': 'Pink',
  '#AD1457': 'Dark pink',
  '#6A1B9A': 'Purple',
  '#5E35B1': 'Violet',
  '#283593': 'Indigo',
  '#1565C0': 'Blue',
  '#0277BD': 'Light blue',
  '#0097A7': 'Cyan',
  '#00796B': 'Teal',
  '#2E7D32': 'Green',
  '#558B2F': 'Olive',
  '#F9A825': 'Yellow',
  '#E65100': 'Orange',
  '#6D4C41': 'Brown',
  '#546E7A': 'Grey',
};

/// Icon keys that suit a category; see `appIcons`.
const List<String> categoryIconKeys = [
  'food',
  'cafe',
  'groceries',
  'shopping',
  'clothes',
  'transport',
  'car',
  'fuel',
  'travel',
  'rent',
  'repairs',
  'bills',
  'electricity',
  'internet',
  'mobile',
  'subscriptions',
  'entertainment',
  'sports',
  'health',
  'medicine',
  'personal_care',
  'children',
  'pets',
  'education',
  'insurance',
  'emi',
  'tax',
  'gift',
  'charity',
  'salary',
  'business',
  'project',
  'freelance',
  'interest',
  'savings',
  'cash',
  'other',
];

/// Reads a stored `#RRGGBB` colour.
Color categoryColor(String hex) =>
    Color(0xFF000000 | int.parse(hex.substring(1), radix: 16));

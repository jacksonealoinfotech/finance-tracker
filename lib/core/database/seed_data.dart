import 'package:finanace_tracker/core/database/database_schema.dart';
import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:sqflite/sqflite.dart';

/// Fixed ids of the default categories.
///
/// Every install uses the same ids, so code can refer to a default category
/// even after the user renames it. Never change a released id.
abstract final class DefaultCategoryIds {
  static const salary = '1204ce02-88ff-5dc4-8e78-6c29e73c235e';
  static const projectIncome = 'c02ae2f4-1f92-502d-a071-065e5775f9c8';
  static const freelance = '7fd71b81-cb22-5d46-abf6-9cc3ac38b03a';
  static const business = '97394f07-f11b-58a1-a2f3-9e7fc69f1648';
  static const investmentReturns = '3c46637e-5b24-5f58-87eb-d57d64036561';
  static const otherIncome = '22f2ae97-9199-5979-a93b-ed0f78f7144e';
  static const food = 'c04e13f3-7267-5fb6-aa22-14925d033a14';
  static const groceries = '081b6634-65f8-5184-bc02-4ad2c0cb6591';
  static const transportation = 'c9bb03c8-f74f-529a-ae43-bd72138a1be3';
  static const fuel = '8759d7ba-3af2-5eeb-b874-29d9a02e2071';
  static const shopping = '99fa3d4c-c961-51e8-96d7-727b328f2aee';
  static const rent = 'd0a7bf3b-746d-57fd-b810-87e39439557d';
  static const emi = '5a938eb6-9580-5da8-8855-b369346f4401';
  static const utilities = 'a0a4e09e-69d8-5c09-92b5-686bf3a637c7';
  static const internet = '92687445-a522-597f-8e04-196769e80c52';
  static const mobileRecharge = 'e0046eff-4c3a-579b-b8e2-a8d3703c532e';
  static const medical = '19e818f3-758f-56db-82f7-511c0ac8054d';
  static const entertainment = 'c5439ec8-17b3-5d30-a47f-11f42a4353b4';
  static const education = '14d56efb-fc7b-5e04-9ae0-328c93267950';
  static const travel = '77d7cb20-bb0d-55f8-aaae-475d4b232128';
  static const insurance = '30b50386-a943-54f4-aedd-206065be8361';
  static const subscriptions = '37eff0a4-eac1-51ea-b691-03c118666866';
  static const personalCare = '2c6cb144-b6a1-5128-8faf-e4bbf257274e';
  static const otherExpenses = '060de23c-da5f-508e-b8d1-1e152bda8907';
}

/// Id, name, icon key and colour.
typedef _Category = (String, String, String, String);

/// Records that every new database starts with.
abstract final class SeedData {
  static const List<_Category> _income = [
    (DefaultCategoryIds.salary, 'Salary', 'salary', '#2E7D32'),
    (DefaultCategoryIds.projectIncome, 'Project Income', 'project', '#00796B'),
    (DefaultCategoryIds.freelance, 'Freelance', 'freelance', '#00838F'),
    (DefaultCategoryIds.business, 'Business', 'business', '#1565C0'),
    (
      DefaultCategoryIds.investmentReturns,
      'Investment Returns',
      'interest',
      '#5E35B1',
    ),
    (DefaultCategoryIds.otherIncome, 'Other Income', 'other', '#546E7A'),
  ];

  static const List<_Category> _expense = [
    (DefaultCategoryIds.food, 'Food', 'food', '#E65100'),
    (DefaultCategoryIds.groceries, 'Groceries', 'groceries', '#558B2F'),
    (
      DefaultCategoryIds.transportation,
      'Transportation',
      'transport',
      '#1565C0',
    ),
    (DefaultCategoryIds.fuel, 'Fuel', 'fuel', '#6D4C41'),
    (DefaultCategoryIds.shopping, 'Shopping', 'shopping', '#AD1457'),
    (DefaultCategoryIds.rent, 'Rent', 'rent', '#4527A0'),
    (DefaultCategoryIds.emi, 'EMI', 'emi', '#283593'),
    (DefaultCategoryIds.utilities, 'Utilities', 'bills', '#F9A825'),
    (DefaultCategoryIds.internet, 'Internet', 'internet', '#0277BD'),
    (DefaultCategoryIds.mobileRecharge, 'Mobile Recharge', 'mobile', '#00838F'),
    (DefaultCategoryIds.medical, 'Medical', 'health', '#C62828'),
    (
      DefaultCategoryIds.entertainment,
      'Entertainment',
      'entertainment',
      '#6A1B9A',
    ),
    (DefaultCategoryIds.education, 'Education', 'education', '#00695C'),
    (DefaultCategoryIds.travel, 'Travel', 'travel', '#0097A7'),
    (DefaultCategoryIds.insurance, 'Insurance', 'insurance', '#37474F'),
    (
      DefaultCategoryIds.subscriptions,
      'Subscriptions',
      'subscriptions',
      '#5E35B1',
    ),
    (
      DefaultCategoryIds.personalCare,
      'Personal Care',
      'personal_care',
      '#D81B60',
    ),
    (DefaultCategoryIds.otherExpenses, 'Other Expenses', 'other', '#546E7A'),
  ];

  /// Adds the default categories that are missing. Existing categories are
  /// left alone, including defaults that the user renamed or deactivated.
  static Future<void> insertDefaultCategories(DatabaseExecutor db) async {
    final now = utcTimestamp();
    final batch = db.batch();
    for (final (type, items) in [('income', _income), ('expense', _expense)]) {
      for (final (id, name, icon, color) in items) {
        batch.insert(Tables.categories, {
          'id': id,
          'name': name,
          'type': type,
          'icon': icon,
          'color': color,
          'is_default': 1,
          'created_at': now,
          'updated_at': now,
        }, conflictAlgorithm: ConflictAlgorithm.ignore);
      }
    }
    await batch.commit(noResult: true);
  }
}

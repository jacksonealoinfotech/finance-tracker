import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:flutter/foundation.dart';

/// What the user does; can be used later to suggest categories and budgets.
enum Occupation {
  student('Student'),
  employee('Employee'),
  businessOwner('Business owner'),
  freelancer('Freelancer'),
  homemaker('Homemaker'),
  retired('Retired'),
  other('Other');

  Occupation(this.label);

  final String label;
}

@immutable
class UserProfile {
  const UserProfile({
    required this.name,
    required this.currency,
    required this.occupation,
  });

  final String name;
  final AppCurrency currency;
  final Occupation occupation;

  @override
  bool operator ==(Object other) =>
      other is UserProfile &&
      name == other.name &&
      currency == other.currency &&
      occupation == other.occupation;

  @override
  int get hashCode => Object.hash(name, currency, occupation);
}

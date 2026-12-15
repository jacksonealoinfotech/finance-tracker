import 'dart:convert';

import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/features/profile/domain/user_profile.dart';

/// The profile as text, for the phone storage and for backups.
abstract final class UserProfileJson {
  static String encode(UserProfile profile) => jsonEncode({
    'name': profile.name,
    'currency': profile.currency.name,
    'occupation': profile.occupation.name,
  });

  /// `null` when there is no profile or it cannot be read.
  static UserProfile? decode(String? encoded) {
    if (encoded == null) return null;
    return safeCallSync(() {
      final json = jsonDecode(encoded) as Map<String, dynamic>;
      return UserProfile(
        name: json['name'] as String,
        currency: AppCurrency.values.byName(json['currency'] as String),
        occupation: Occupation.values.byName(json['occupation'] as String),
      );
    }).getOrNull();
  }
}

import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/features/profile/presentation/profile_cubit.dart';
import 'package:finanace_tracker/features/security/presentation/bloc/app_lock_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

extension MoneyContextExtension on BuildContext {
  /// Formats paise/cents in [currencyCode], or else the user's currency. Call
  /// only inside `build`. Shows dots when the user hides amounts.
  String money(int minorUnits, {String? currencyCode}) {
    final currency =
        AppCurrency.fromCode(currencyCode) ??
        watch<ProfileCubit>().state?.currency;
    if (watch<AppLockCubit>().state.settings.hideAmounts) {
      return '${(currency ?? AppCurrency.inr).symbol} ••••';
    }
    return Formatters.formatCurrency(minorUnits, currency: currency);
  }
}

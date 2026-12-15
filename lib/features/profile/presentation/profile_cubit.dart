import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/features/accounts/domain/repositories/account_repository.dart';
import 'package:finanace_tracker/features/profile/domain/profile_repository.dart';
import 'package:finanace_tracker/features/profile/domain/user_profile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';

/// Holds the user's profile; `null` until setup has been completed.
@lazySingleton
class ProfileCubit extends Cubit<UserProfile?> {
  ProfileCubit(this._repository, this._accounts)
    : super(_repository.getProfile());

  final ProfileRepository _repository;
  final AccountRepository _accounts;

  Future<Result<void>> save(UserProfile profile) async {
    final result = await _repository.saveProfile(profile);
    if (result.isSuccess) emit(profile);
    return result;
  }

  /// How many accounts use [currency], with hidden ones.
  Future<Result<int>> countAccounts(AppCurrency currency) async =>
      (await _accounts.getAccounts(includeInactive: true)).map(
        (accounts) => accounts
            .where((account) => account.currencyCode == currency.code)
            .length,
      );

  /// Changes the currency of the user, and with [includeAccounts] also of the
  /// accounts in the old one. Amounts are not converted.
  Future<Result<void>> changeCurrency(
    AppCurrency currency, {
    required bool includeAccounts,
  }) async {
    final old = state!;
    final saved = await save(
      UserProfile(
        name: old.name,
        currency: currency,
        occupation: old.occupation,
      ),
    );
    if (saved.isFailure || !includeAccounts) return saved;

    final changed = await _accounts.changeCurrency(
      from: old.currency.code,
      to: currency.code,
    );
    // Either both change or none.
    if (changed.isFailure) await save(old);
    return changed;
  }
}

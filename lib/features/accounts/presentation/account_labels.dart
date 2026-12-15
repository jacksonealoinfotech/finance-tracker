import 'package:finanace_tracker/features/accounts/domain/entities/account.dart';
import 'package:finanace_tracker/features/shared/presentation/app_icons.dart';
import 'package:flutter/widgets.dart';

extension AccountTypeLabels on AccountType {
  String get label => switch (this) {
    AccountType.cash => 'Cash',
    AccountType.bank => 'Bank account',
    AccountType.savings => 'Savings account',
    AccountType.creditCard => 'Credit card',
    AccountType.other => 'Other',
  };

  IconData get icon => iconForKey(switch (this) {
    AccountType.cash => 'cash',
    AccountType.bank => 'bank',
    AccountType.savings => 'savings',
    AccountType.creditCard => 'card',
    AccountType.other => 'wallet',
  });

  /// Cash has no bank name or number.
  bool get hasBankDetails => switch (this) {
    AccountType.bank || AccountType.savings || AccountType.creditCard => true,
    AccountType.cash || AccountType.other => false,
  };
}

extension AccountLabels on Account {
  /// For example `HDFC Bank •••• 1234`, or the type when there are no details.
  String get subtitle {
    final details = [
      ?institutionName,
      if (lastFourDigits case final digits?) '•••• $digits',
    ];
    return details.isEmpty ? type.label : details.join(' ');
  }
}

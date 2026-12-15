/// Currencies the user can choose.
///
/// Amounts are stored in hundredths (paise, cents), so every currency here
/// must have two decimal places. Do not add JPY or KWD without changing that.
enum AppCurrency {
  inr('INR', '₹', 'Indian Rupee', 'en_IN'),
  usd('USD', r'$', 'US Dollar', 'en_US'),
  eur('EUR', '€', 'Euro', 'en_IE'),
  gbp('GBP', '£', 'British Pound', 'en_GB'),
  aed('AED', 'AED ', 'UAE Dirham', 'en_US'),
  sgd('SGD', r'S$', 'Singapore Dollar', 'en_SG'),
  aud('AUD', r'A$', 'Australian Dollar', 'en_AU'),
  cad('CAD', r'C$', 'Canadian Dollar', 'en_CA');

  AppCurrency(this.code, this.symbol, this.label, this.locale);

  /// The currency with this ISO [code], e.g. `INR`.
  static AppCurrency? fromCode(String? code) =>
      values.where((currency) => currency.code == code).firstOrNull;

  final String code;
  final String symbol;
  final String label;

  /// Controls digit grouping, e.g. 1,23,456 for India.
  final String locale;
}

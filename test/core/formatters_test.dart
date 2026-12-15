import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('formats paise as rupees with Indian digit grouping', () {
    expect(Formatters.formatCurrency(12345650), '₹1,23,456.50');
    expect(Formatters.formatCurrency(5), '₹0.05');
    expect(Formatters.formatCurrency(-10000), '-₹100.00');
  });

  test('formats the selected currency', () {
    String format(AppCurrency currency) =>
        Formatters.formatCurrency(12345650, currency: currency);

    expect(format(AppCurrency.usd), r'$123,456.50');
    expect(format(AppCurrency.eur), '€123,456.50');
    expect(format(AppCurrency.aed), 'AED 123,456.50');
  });
}

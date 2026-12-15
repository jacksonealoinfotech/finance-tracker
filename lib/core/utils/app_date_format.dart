/// How dates are written in the app. The names are saved; never change them.
enum AppDateFormat {
  monthFirst('MMM d, y'),
  dayFirst('d MMM y'),
  dayFirstNumeric('dd/MM/y'),
  monthFirstNumeric('MM/dd/y'),
  yearFirst('y-MM-dd');

  AppDateFormat(this.pattern);

  final String pattern;
}

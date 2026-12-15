import 'package:finanace_tracker/app.dart';
import 'package:finanace_tracker/bootstrap.dart';
import 'package:finanace_tracker/core/config/flavor.dart';

void main() {
  bootstrap(flavor: Flavor.staging, builder: () => const App());
}

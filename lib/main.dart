import 'package:finanace_tracker/app.dart';
import 'package:finanace_tracker/bootstrap.dart';
import 'package:finanace_tracker/core/config/flavor.dart';

/// Default local run entry point (defaults to dev flavor).
void main() {
  bootstrap(flavor: Flavor.dev, builder: () => const App());
}

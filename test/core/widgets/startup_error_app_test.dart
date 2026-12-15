import 'package:finanace_tracker/core/widgets/views/startup_error_app.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('explains the problem and can retry', (tester) async {
    var retries = 0;
    await tester.pumpWidget(StartupErrorApp(onRetry: () => retries++));

    expect(find.text('Your data could not be opened'), findsOneWidget);
    await tester.tap(find.text('Try Again'));
    expect(retries, 1);
  });
}

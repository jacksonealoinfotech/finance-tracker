import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/features/profile/domain/profile_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_launcher.dart';

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

  testWidgets('first launch: introduction, details form, then home', (
    tester,
  ) async {
    await launch(tester);
    expect(find.text('Track your money'), findsOneWidget);
    await tapText(tester, 'Next');
    await tapText(tester, 'Next');
    await tapText(tester, 'Get started');
    await tapText(tester, 'Set up my profile');
    expect(find.text('Tell us about you'), findsOneWidget);

    await tapText(tester, 'Continue');
    expect(find.text('Please choose one'), findsOneWidget);
    expect(find.text('Tell us about you', skipOffstage: false), findsOneWidget);

    await tester.enterText(find.byType(EditableText), ' Asha ');
    await tapText(tester, 'Indian Rupee (₹)');
    await tester.tap(find.text(r'US Dollar ($)').last);
    await tester.pumpAndSettle();
    await tapText(tester, 'Student');
    await tapText(tester, 'Continue');

    expect(find.text('Hello, Asha'), findsOneWidget);
    expect(find.textContaining(r'$'), findsWidgets);
    expect(getIt<ProfileRepository>().getProfile()?.name, 'Asha');
  });

  testWidgets('returning user goes to home and can use every tab', (
    tester,
  ) async {
    await launch(tester, savedProfile: savedProfile);
    expect(find.text('Hello, Ravi'), findsOneWidget);

    await tapText(tester, 'Transactions');
    expect(find.text('No transactions yet'), findsOneWidget);
    await tapText(tester, 'Schedules');
    expect(find.text('Manage'), findsOneWidget);
    await tapText(tester, 'Insights');
    expect(find.text('No insights yet'), findsOneWidget);
    await tapText(tester, 'Settings');
    expect(find.text('Employee • INR'), findsOneWidget);

    await tapText(tester, 'Ravi');
    await tester.enterText(find.byType(EditableText), 'Ravi K');
    await tester.pumpAndSettle();
    await tapText(tester, 'Save');
    expect(find.text('Edit profile'), findsNothing);
    expect(find.text('Ravi K'), findsOneWidget);
    expect(getIt<ProfileRepository>().getProfile()?.name, 'Ravi K');
  });

  testWidgets('unreadable saved profile starts setup again', (tester) async {
    await launch(tester, savedProfile: 'not json');
    expect(find.text('Track your money'), findsOneWidget);
  });
}

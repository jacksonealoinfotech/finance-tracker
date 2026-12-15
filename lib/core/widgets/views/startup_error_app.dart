import 'package:finanace_tracker/core/theme/app_theme.dart';
import 'package:finanace_tracker/core/widgets/views/state_views.dart';
import 'package:flutter/material.dart';

/// Shown instead of the app when the database cannot be opened.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    home: Scaffold(
      body: SafeArea(
        child: ErrorView(
          title: 'Your data could not be opened',
          message: 'Nothing has been deleted. Please try again.',
          onRetry: onRetry,
        ),
      ),
    ),
  );
}

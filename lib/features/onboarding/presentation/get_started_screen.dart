import 'package:finanace_tracker/core/responsive/app_insets.dart';
import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/widgets/buttons/app_button.dart';
import 'package:flutter/material.dart';

/// Last step before the user enters their details.
class GetStartedScreen extends StatelessWidget {
  const GetStartedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final foreground = context.colors.onPrimary;

    Widget point(IconData icon, String text) => Padding(
      padding: AppInsets.vXs,
      child: Row(
        children: [
          Icon(icon, color: foreground),
          Gap.h12,
          Expanded(
            child: Text(
              text,
              style: context.text.bodyLarge?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: context.gradients.primaryGradient),
        child: SafeArea(
          child: Padding(
            padding: AppInsets.allLg,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.account_balance_wallet_rounded,
                            size: 72,
                            color: foreground,
                          ),
                          Gap.v24,
                          Text(
                            'Your money, in one place',
                            style: context.text.headlineMedium?.copyWith(
                              color: foreground,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Gap.v16,
                          point(Icons.person_off_outlined, 'No account needed'),
                          point(Icons.wifi_off_rounded, 'Works offline'),
                          point(
                            Icons.smartphone_rounded,
                            'Your data stays on this device',
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                AppButton(
                  text: 'Set up my profile',
                  variant: ButtonVariant.tonal,
                  isFullWidth: true,
                  onPressed: () => const SetupRoute().push<void>(context),
                ),
                Gap.v8,
                SizedBox(
                  width: double.infinity,
                  child: TextButton(
                    style: TextButton.styleFrom(foregroundColor: foreground),
                    onPressed: () => const BackupRoute().push<void>(context),
                    child: const Text('Restore a backup'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

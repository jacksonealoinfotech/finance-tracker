import 'package:finanace_tracker/core/responsive/app_spacing.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:flutter/material.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  // Keep in step with `version` in pubspec.yaml.
  static const _version = '1.0.0';

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'About',
      body: PageList(
        children: [
          Center(
            child: Column(
              children: [
                Icon(
                  Icons.account_balance_wallet_rounded,
                  size: 72,
                  color: context.colors.primary,
                ),
                Gap.v12,
                Text(
                  'Finance Tracker',
                  style: context.text.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text('Version $_version'),
              ],
            ),
          ),
          CardGroup(
            children: [
              const EntryTile(
                icon: Icons.smartphone_rounded,
                title: 'Private by design',
                subtitle: 'Your data stays on this device',
              ),
              EntryTile(
                icon: Icons.slideshow_rounded,
                title: 'View the introduction',
                onTap: () => const OnboardingRoute().push<void>(context),
              ),
              EntryTile(
                icon: Icons.description_outlined,
                title: 'Open-source licences',
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Finance Tracker',
                  applicationVersion: _version,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

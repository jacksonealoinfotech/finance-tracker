import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/widgets/display/common_components.dart';
import 'package:finanace_tracker/features/profile/presentation/profile_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Settings tab: links to everything that is not used every day.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileCubit>().state;

    return AppPage(
      title: 'Settings',
      isTab: true,
      body: PageList(
        children: [
          if (profile != null)
            CardGroup(
              title: 'Profile',
              children: [
                ListTile(
                  leading: AppAvatar(name: profile.name),
                  title: Text(profile.name),
                  subtitle: Text(
                    '${profile.occupation.label} • ${profile.currency.code}',
                  ),
                  trailing: const Icon(Icons.edit_outlined),
                  onTap: () => const EditProfileRoute().push<void>(context),
                ),
              ],
            ),
          CardGroup(
            title: 'Money',
            children: [
              EntryTile(
                icon: Icons.account_balance_wallet_outlined,
                title: 'Accounts',
                onTap: () => const AccountsRoute().push<void>(context),
              ),
              EntryTile(
                icon: Icons.swap_horiz_rounded,
                title: 'Transfers',
                onTap: () => const TransfersRoute().push<void>(context),
              ),
              EntryTile(
                icon: Icons.category_outlined,
                title: 'Categories',
                onTap: () => const CategoriesRoute().push<void>(context),
              ),
              EntryTile(
                icon: Icons.trending_up_rounded,
                title: 'Income',
                onTap: () => const IncomeOverviewRoute().push<void>(context),
              ),
              EntryTile(
                icon: Icons.pie_chart_outline_rounded,
                title: 'Budgets',
                onTap: () => const BudgetsRoute().push<void>(context),
              ),
              EntryTile(
                icon: Icons.savings_outlined,
                title: 'Savings goals',
                onTap: () => const GoalsRoute().push<void>(context),
              ),
              EntryTile(
                icon: Icons.handshake_outlined,
                title: 'Borrowed money',
                onTap: () => const DebtsRoute().push<void>(context),
              ),
              EntryTile(
                icon: Icons.people_outline_rounded,
                title: 'Family members',
                onTap: () => const FamilyRoute().push<void>(context),
              ),
            ],
          ),
          CardGroup(
            title: 'Data',
            children: [
              EntryTile(
                icon: Icons.summarize_outlined,
                title: 'Reports and export',
                onTap: () => const ReportsRoute().push<void>(context),
              ),
              EntryTile(
                icon: Icons.backup_outlined,
                title: 'Backup and restore',
                onTap: () => const BackupRoute().push<void>(context),
              ),
            ],
          ),
          CardGroup(
            title: 'App',
            children: [
              EntryTile(
                icon: Icons.tune_rounded,
                title: 'App preferences',
                subtitle: 'Currency, theme, date format and reminders',
                onTap: () => const PreferencesRoute().push<void>(context),
              ),
              EntryTile(
                icon: Icons.lock_outline_rounded,
                title: 'App lock and privacy',
                subtitle: 'PIN, fingerprint or face, hidden amounts',
                onTap: () => const AppLockRoute().push<void>(context),
              ),
              EntryTile(
                icon: Icons.shield_outlined,
                title: 'Security self-check',
                onTap: () => const SecurityCheckRoute().push<void>(context),
              ),
              EntryTile(
                icon: Icons.info_outline_rounded,
                title: 'About',
                onTap: () => const AboutRoute().push<void>(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

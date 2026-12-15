import 'package:finanace_tracker/features/shared/presentation/choice_sheet.dart';
import 'package:finanace_tracker/features/settings/presentation/change_currency.dart';
import 'package:finanace_tracker/features/settings/presentation/bloc/preferences_cubit.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/core/utils/app_date_format.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/budgets/domain/entities/budget.dart';
import 'package:finanace_tracker/features/settings/domain/repositories/settings_repository.dart';
import 'package:finanace_tracker/features/settings/presentation/bloc/reminder_settings_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:finanace_tracker/core/localization/locale_cubit.dart';
import 'package:finanace_tracker/core/widgets/display/common_components.dart';
import 'package:finanace_tracker/features/profile/presentation/profile_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class PreferencesScreen extends StatelessWidget {
  const PreferencesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesCubit>().state;
    final cubit = context.read<PreferencesCubit>();
    final localeCubit = context.watch<LocaleCubit>();
    final currency = context.watch<ProfileCubit>().state?.currency;

    return AppPage(
      title: 'App preferences',
      body: PageList(
        children: [
          const SectionHeader(title: 'Theme'),
          SegmentedButton<ThemeMode>(
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(value: ThemeMode.system, label: Text('System')),
              ButtonSegment(value: ThemeMode.light, label: Text('Light')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
            ],
            selected: {preferences.themeMode},
            onSelectionChanged: (modes) =>
                _showProblem(cubit.setThemeMode(modes.first)),
          ),
          CardGroup(
            title: 'Region',
            children: [
              EntryTile(
                icon: Icons.payments_outlined,
                title: 'Currency',
                subtitle: currency == null
                    ? null
                    : '${currency.label} (${currency.symbol.trim()})',
                onTap: () => changeCurrency(context),
              ),
              EntryTile(
                icon: Icons.event_outlined,
                title: 'Date format',
                subtitle: _example(preferences.dateFormat),
                onTap: () => _chooseDateFormat(context),
              ),
              EntryTile(
                icon: Icons.language_rounded,
                title: 'Language',
                subtitle: 'These screens are in English only for now',
                value: localeCubit.state.languageCode.toUpperCase(),
                onTap: localeCubit.toggleLocale,
              ),
            ],
          ),
          const _Reminders(),
        ],
      ),
    );
  }
}

/// Today, as [format] writes it.
String _example(AppDateFormat format) =>
    Formatters.formatDate(DateTime.now(), format: format);

Future<void> _chooseDateFormat(BuildContext context) async {
  final cubit = context.read<PreferencesCubit>();
  final format = await showChoiceSheet(
    context: context,
    title: 'Date format',
    options: AppDateFormat.values,
    labelOf: _example,
    selected: cubit.state.dateFormat,
  );
  if (format != null) await _showProblem(cubit.setDateFormat(format));
}

Future<void> _chooseReminderTime(BuildContext context) async {
  final cubit = context.read<PreferencesCubit>();
  final time = await showTimePicker(
    context: context,
    initialTime: cubit.state.reminderTime,
    helpText: 'Remind me at',
  );
  if (time != null) await _showProblem(cubit.setReminderTime(time));
}

Future<void> _showProblem(Future<Result<void>> saving) async {
  if (await saving case FailureResult(:final failure)) {
    MessengerService.showError(failure.message);
  }
}

class _Reminders extends StatelessWidget {
  const _Reminders();

  @override
  Widget build(BuildContext context) {
    return BlocProvider<ReminderSettingsCubit>(
      create: (_) => getIt<ReminderSettingsCubit>(),
      child: Builder(
        builder: (context) {
          final settings = context
              .watch<ReminderSettingsCubit>()
              .state
              ?.getOrNull();
          if (settings == null) return const SizedBox.shrink();

          return CardGroup(
            title: 'Notifications',
            children: [
              EntryTile(
                icon: Icons.schedule_rounded,
                title: 'Reminder time',
                subtitle: 'For payment and income reminders',
                value: context
                    .watch<PreferencesCubit>()
                    .state
                    .reminderTime
                    .format(context),
                onTap: () => _chooseReminderTime(context),
              ),
              ToggleTile(
                title: 'Payment reminders',
                subtitle:
                    'For EMIs and recurring expenses, and once if overdue',
                initialValue: settings.payments,
                onChanged: (isOn) =>
                    _save(context, SettingKeys.paymentReminders, isOn: isOn),
              ),
              ToggleTile(
                title: 'Income reminders',
                subtitle: 'On the day that salary or other income is expected',
                initialValue: settings.income,
                onChanged: (isOn) =>
                    _save(context, SettingKeys.salaryReminders, isOn: isOn),
              ),
              ToggleTile(
                title: 'Budget alerts',
                subtitle:
                    'At ${BudgetProgress.warningPercent}% of a budget, and '
                    'when you go over it',
                initialValue: settings.budgets,
                onChanged: (isOn) =>
                    _save(context, SettingKeys.budgetAlerts, isOn: isOn),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _save(
    BuildContext context,
    String key, {
    required bool isOn,
  }) async {
    final result = await context.read<ReminderSettingsCubit>().setEnabled(
      key,
      isOn: isOn,
    );
    switch (result) {
      case Success(data: true):
        break;
      case Success():
        MessengerService.showSnackBar(
          message: 'Allow notifications for this app in your phone settings.',
        );
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
    }
  }
}

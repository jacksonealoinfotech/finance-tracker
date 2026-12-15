import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/router/app_routes.dart';
import 'package:finanace_tracker/core/theme/theme_context_extensions.dart';
import 'package:finanace_tracker/core/utils/formatters.dart';
import 'package:finanace_tracker/core/widgets/feedback/app_dialogs.dart';
import 'package:finanace_tracker/core/widgets/feedback/messenger_service.dart';
import 'package:finanace_tracker/features/backup/domain/backup.dart';
import 'package:finanace_tracker/features/backup/presentation/bloc/backup_cubit.dart';
import 'package:finanace_tracker/features/settings/presentation/bloc/preferences_cubit.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/cards.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// Saves all data to a file, and replaces it with such a file. Also opened on
/// the first launch, to move to a new phone.
class BackupScreen extends StatelessWidget {
  const BackupScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: 'Backup and restore',
      body: BlocProvider<BackupCubit>(
        create: (_) => getIt<BackupCubit>(),
        child: LoadView<BackupCubit, BackupStatus>(
          builder: (_, status) => _Backup(status: status),
        ),
      ),
    );
  }
}

enum _Task { save, restore, undo }

class _Backup extends StatefulWidget {
  const _Backup({required this.status});

  final BackupStatus status;

  @override
  State<_Backup> createState() => _BackupState();
}

class _BackupState extends State<_Backup> {
  late final BackupCubit _cubit = context.read<BackupCubit>();
  _Task? _running;

  /// Runs one task at a time.
  Future<void> _run(_Task task, Future<void> Function() action) async {
    setState(() => _running = task);
    await action();
    if (mounted) setState(() => _running = null);
  }

  Future<void> _save() async {
    switch (await _cubit.saveBackup()) {
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
      case Success(data: true):
        MessengerService.showSuccess('Backup saved');
      case Success():
    }
  }

  Future<void> _restore() async {
    final hadData = _cubit.hasData;
    switch (await _cubit.chooseBackup()) {
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
      case Success(data: final backup?):
        if (!mounted) return;
        final confirmed = await AppDialogs.showConfirmDialog(
          context: context,
          title: 'Restore this backup?',
          message: [
            _describe(backup.summary),
            if (hadData)
              'It replaces everything in the app now. You can undo this later.',
          ].join('\n\n'),
          confirmText: 'Restore',
          isDestructive: hadData,
        );
        if (confirmed && mounted) {
          await _replaceData(() => _cubit.restore(backup), 'Backup restored');
        }
      case Success():
    }
  }

  Future<void> _undo() async {
    final date = _format(widget.status.undoDate!);
    final confirmed = await AppDialogs.showConfirmDialog(
      context: context,
      title: 'Undo the last restore?',
      message:
          'The app goes back to your data from before the restore on $date. '
          'Everything you added since then is deleted.',
      confirmText: 'Undo restore',
      isDestructive: true,
    );
    if (confirmed && mounted) {
      await _replaceData(_cubit.undoRestore, 'Your earlier data is back');
    }
  }

  Future<void> _replaceData(
    Future<Result<void>> Function() action,
    String message,
  ) async {
    // The user may leave this page before it is done.
    final router = GoRouter.of(context);
    switch (await action()) {
      case FailureResult(:final failure):
        MessengerService.showError(failure.message);
      case Success():
        // Pages that are still open may show records that are gone.
        router.go(const HomeRoute().location);
        MessengerService.showSuccess(message);
    }
  }

  // Also for dialogs, so not `context.dateTime`.
  String _format(DateTime date) => Formatters.formatDateTime(
    date.toLocal(),
    format: context.read<PreferencesCubit>().state.dateFormat,
  );

  String _describe(BackupSummary summary) {
    String count(int count, String noun) =>
        '$count $noun${count == 1 ? '' : 's'}';
    return '${_format(summary.createdAt)}\n'
        '${count(summary.accountCount, 'account')}, '
        '${count(summary.transactionCount, 'transaction')}';
  }

  @override
  Widget build(BuildContext context) {
    final BackupStatus(:lastBackupAt, :undoDate) = widget.status;
    final isIdle = _running == null;

    return PageList(
      children: [
        CardGroup(
          children: [
            if (_cubit.hasData)
              EntryTile(
                icon: Icons.backup_outlined,
                title: 'Save a backup',
                subtitle: _running == _Task.save
                    ? 'Creating the backup…'
                    : lastBackupAt == null
                    ? 'No backup yet'
                    : 'Last backup: ${_format(lastBackupAt)}',
                onTap: isIdle ? () => _run(_Task.save, _save) : null,
              ),
            EntryTile(
              icon: Icons.settings_backup_restore_rounded,
              title: 'Restore a backup',
              subtitle: _running == _Task.restore
                  ? 'Restoring…'
                  : 'Choose a backup file',
              onTap: isIdle ? () => _run(_Task.restore, _restore) : null,
            ),
            if (undoDate != null)
              EntryTile(
                icon: Icons.undo_rounded,
                title: 'Undo the last restore',
                subtitle: _running == _Task.undo
                    ? 'Restoring…'
                    : 'Restored on ${_format(undoDate)}',
                onTap: isIdle ? () => _run(_Task.undo, _undo) : null,
              ),
          ],
        ),
        Card(
          color: context.colors.tertiaryContainer,
          child: ListTile(
            iconColor: context.colors.onTertiaryContainer,
            textColor: context.colors.onTertiaryContainer,
            leading: const Icon(Icons.lock_open_rounded),
            title: const Text('Backup files are not encrypted'),
            subtitle: const Text(
              'Anyone who has the file can read your records. Keep it '
              'somewhere private, and not only on this phone.',
            ),
          ),
        ),
      ],
    );
  }
}

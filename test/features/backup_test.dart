import 'dart:async';
import 'dart:typed_data';

import 'package:finanace_tracker/core/config/env.dart';
import 'package:finanace_tracker/core/config/flavor.dart';
import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/core/error/failure.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/services/files/file_picker_service.dart';
import 'package:finanace_tracker/core/utils/app_currency.dart';
import 'package:finanace_tracker/features/backup/domain/backup.dart';
import 'package:finanace_tracker/features/backup/domain/backup_repository.dart';
import 'package:finanace_tracker/features/profile/domain/user_profile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_launcher.dart';

class _FakeFiles implements FilePickerService {
  bool saves = true;
  Uint8List? chosen = Uint8List(1);
  final List<String> saved = [];

  @override
  Future<bool> save({required String name, required Uint8List bytes}) async {
    if (saves) saved.add(name);
    return saves;
  }

  @override
  Future<Uint8List?> open({required int maxBytes}) async => chosen;
}

/// Without real files, which do not work with the fake time of widget tests.
/// `data/backup_test.dart` tests the real one.
class _FakeBackups implements BackupRepository {
  static const _asha = UserProfile(
    name: 'Asha',
    currency: AppCurrency.inr,
    occupation: Occupation.student,
  );

  final _changes = StreamController<void>.broadcast();
  DateTime? lastBackupAt;
  DateTime? undoDate;
  Failure? problem;
  int restores = 0;

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<Result<BackupStatus>> getStatus() async => Result.success(
    BackupStatus(lastBackupAt: lastBackupAt, undoDate: undoDate),
  );

  @override
  Future<Result<BackupFile>> createBackup() async => Result.success((
    name: 'backup.db',
    createdAt: DateTime(2026, 1, 10, 9, 30),
    bytes: Uint8List(1),
  ));

  @override
  Future<Result<void>> markSaved(BackupFile file) async {
    lastBackupAt = file.createdAt;
    _changes.add(null);
    return const Result.success(null);
  }

  @override
  Future<Result<BackupSummary>> inspect(Uint8List bytes) async =>
      switch (problem) {
        final problem? => Result.failure(problem),
        null => Result.success(
          BackupSummary(
            createdAt: DateTime(2026, 1, 10, 9, 30),
            accountCount: 1,
            transactionCount: 12,
            profile: _asha,
          ),
        ),
      };

  @override
  Future<Result<UserProfile?>> restore(Uint8List bytes) async {
    restores++;
    undoDate = DateTime(2026, 1, 11, 8);
    return const Result.success(_asha);
  }

  @override
  Future<Result<UserProfile?>> undoRestore() async {
    undoDate = null;
    return const Result.success(
      UserProfile(
        name: 'Ravi',
        currency: AppCurrency.inr,
        occupation: Occupation.employee,
      ),
    );
  }

  @override
  Future<void> deleteUndoCopy() async {}
}

void main() {
  setUpAll(() => AppEnv.initialize(appFlavor: Flavor.dev));

  tearDown(resetDependencies);

  late _FakeFiles files;
  late _FakeBackups backups;

  Future<void> start(WidgetTester tester, {String? profile}) => launch(
    tester,
    savedProfile: profile,
    prepare: () async {
      files = _FakeFiles();
      backups = _FakeBackups();
      getIt
        ..unregister<FilePickerService>()
        ..registerSingleton<FilePickerService>(files)
        ..unregister<BackupRepository>()
        ..registerSingleton<BackupRepository>(backups);
    },
  );

  Future<void> openBackup(WidgetTester tester) async {
    await tapText(tester, 'Settings');
    await tapText(tester, 'Backup and restore');
  }

  testWidgets('saves a backup, unless the user cancels', (tester) async {
    await start(tester, profile: savedProfile);
    await openBackup(tester);
    expect(find.text('No backup yet'), findsOneWidget);

    files.saves = false;
    await tapText(tester, 'Save a backup');
    expect(find.text('No backup yet'), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);

    files.saves = true;
    await tapText(tester, 'Save a backup');
    expect(files.saved, ['backup.db']);
    expect(find.text('Backup saved'), findsOneWidget);
    expect(find.text('Last backup: Jan 10, 2026 • 09:30'), findsOneWidget);
  });

  testWidgets('restores after a confirmation, and can undo it', (tester) async {
    await start(tester, profile: savedProfile);
    await openBackup(tester);

    await tapText(tester, 'Restore a backup');
    expect(find.textContaining('1 account, 12 transactions'), findsOneWidget);
    expect(find.textContaining('replaces everything'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect(backups.restores, 0);

    await tapText(tester, 'Restore a backup');
    await tapText(tester, 'Restore');
    expect(backups.restores, 1);
    expect(find.text('Backup restored'), findsOneWidget);
    expect(find.text('Asha'), findsNothing);

    await tapText(tester, 'Home');
    expect(find.text('Hello, Asha'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await openBackup(tester);
    await tapText(tester, 'Undo the last restore');
    await tapText(tester, 'Undo restore');
    expect(find.text('Hello, Ravi'), findsOneWidget);
  });

  testWidgets('explains why a file cannot be restored', (tester) async {
    await start(tester, profile: savedProfile);
    await openBackup(tester);

    files.chosen = null;
    await tapText(tester, 'Restore a backup');
    expect(find.byType(SnackBar), findsNothing);

    files.chosen = Uint8List(1);
    backups.problem = const ValidationFailure(message: 'Not a backup');
    await tapText(tester, 'Restore a backup');
    expect(find.text('Not a backup'), findsOneWidget);
    expect(find.text('Restore this backup?'), findsNothing);
    expect(find.text('Choose a backup file'), findsOneWidget);
  });

  testWidgets('a new phone can start from a backup', (tester) async {
    await start(tester);
    await tapText(tester, 'Skip');
    await tapText(tester, 'Restore a backup');
    expect(find.text('Backup and restore'), findsOneWidget);
    expect(find.text('Save a backup'), findsNothing);

    await tapText(tester, 'Restore a backup');
    expect(find.textContaining('replaces everything'), findsNothing);
    await tapText(tester, 'Restore');
    expect(find.text('Hello, Asha'), findsOneWidget);
  });
}

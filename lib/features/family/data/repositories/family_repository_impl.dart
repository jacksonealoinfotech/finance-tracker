import 'package:finanace_tracker/core/database/app_database.dart';
import 'package:finanace_tracker/core/database/database_exceptions.dart';
import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/core/utils/calendar_date.dart';
import 'package:finanace_tracker/features/family/data/datasources/family_member_local_data_source.dart';
import 'package:finanace_tracker/features/family/data/models/family_member_model.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/features/family/domain/repositories/family_repository.dart';
import 'package:injectable/injectable.dart';

@LazySingleton(as: FamilyRepository)
class FamilyRepositoryImpl implements FamilyRepository {
  FamilyRepositoryImpl(this._database, this._members);

  static const _byName = 'name COLLATE NOCASE, id';

  final AppDatabase _database;
  final FamilyMemberLocalDataSource _members;

  @override
  Stream<void> get changes => _database.changes;

  @override
  Future<Result<FamilyMember>> createMember(FamilyMemberDraft draft) =>
      databaseCall(
        () => _database.transaction((txn) async {
          final id = await _members.insert(txn, FamilyMemberModel.toRow(draft));
          return _members.getById(txn, id);
        }),
      );

  @override
  Future<Result<FamilyMember>> updateMember(
    String id,
    FamilyMemberDraft draft,
  ) => databaseCall(
    () => _database.transaction((txn) async {
      await _members.update(txn, id, FamilyMemberModel.toRow(draft));
      return _members.getById(txn, id);
    }),
  );

  @override
  Future<Result<void>> setMemberActive(String id, {required bool isActive}) =>
      databaseCall(
        () => _database.transaction(
          (txn) => _members.update(txn, id, {'is_active': isActive ? 1 : 0}),
        ),
      );

  @override
  Future<Result<void>> deleteMember(String id) => databaseCall(
    () => _database.transaction((txn) => _members.delete(txn, id)),
  );

  @override
  Future<Result<FamilyMember>> getMember(String id) => databaseCall(
    () async => _members.getById(await _database.connection, id),
  );

  @override
  Future<Result<List<FamilyMember>>> getMembers({
    bool includeInactive = false,
  }) => databaseCall(
    () async => _members.find(
      await _database.connection,
      where: includeInactive ? null : 'is_active = 1',
      orderBy: _byName,
    ),
  );

  @override
  Future<Result<bool>> isInUse(String id) => databaseCall(
    () async => _members.isInUse(await _database.connection, id),
  );

  @override
  Future<Result<List<MemberTotals>>> getTotals({
    required CalendarDate from,
    required CalendarDate to,
    required String currencyCode,
  }) => databaseCall(() async {
    final db = await _database.connection;
    final members = await _members.find(db, orderBy: _byName);
    final totals = await _members.totals(
      db,
      from: from,
      to: to,
      currencyCode: currencyCode,
    );
    return [
      for (final member in [null, ...members])
        MemberTotals(
          member: member,
          incomeMinor: totals[member?.id]?.income ?? 0,
          expenseMinor: totals[member?.id]?.expense ?? 0,
        ),
    ];
  });
}

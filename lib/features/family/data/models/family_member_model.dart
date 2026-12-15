import 'package:finanace_tracker/core/database/local_data_source.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';

abstract final class FamilyMemberModel {
  static FamilyMember fromRow(Row row) => FamilyMember(
    id: row['id']! as String,
    name: row['name']! as String,
    relation: FamilyRelation.values.byCode(row['relation']! as String),
    isActive: row['is_active'] == 1,
    createdAt: DateTime.parse(row['created_at']! as String),
    updatedAt: DateTime.parse(row['updated_at']! as String),
  );

  static Row toRow(FamilyMemberDraft draft) => {
    'name': draft.name.trim(),
    'relation': draft.relation.code,
  };
}

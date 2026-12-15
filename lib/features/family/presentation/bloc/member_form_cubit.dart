import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/features/family/domain/repositories/family_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// The member to edit, or `null` for a new one.
@injectable
class MemberFormCubit extends LoadCubit<FamilyMember?> {
  MemberFormCubit(this._family, @factoryParam this._id)
    : super(_family.changes);

  final FamilyRepository _family;
  final String? _id;

  @override
  Future<Result<FamilyMember?>> fetch() async => switch (_id) {
    final id? => await _family.getMember(id),
    null => const Result.success(null),
  };

  Future<Result<FamilyMember>> save(FamilyMemberDraft draft) => finish(
    () => switch (_id) {
      final id? => _family.updateMember(id, draft),
      null => _family.createMember(draft),
    },
  );
}

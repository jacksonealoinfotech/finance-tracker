import 'package:finanace_tracker/core/result/result.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/features/family/domain/repositories/family_repository.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:injectable/injectable.dart';

/// The members to filter by, hidden ones left out.
@injectable
class MembersCubit extends LoadCubit<List<FamilyMember>> {
  MembersCubit(this._family) : super(_family.changes);

  final FamilyRepository _family;

  @override
  Future<Result<List<FamilyMember>>> fetch() => _family.getMembers();
}

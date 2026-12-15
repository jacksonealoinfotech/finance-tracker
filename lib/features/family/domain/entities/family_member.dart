import 'package:equatable/equatable.dart';
import 'package:finanace_tracker/core/utils/coded_enum.dart';

/// Stands for the user in filters and links. Records of the user have no
/// member at all.
const selfMemberId = 'me';
const selfMemberName = 'Me';

/// What a member is to the user.
enum FamilyRelation implements CodedEnum {
  mother('mother'),
  father('father'),
  brother('brother'),
  sister('sister'),
  wife('wife'),
  husband('husband'),
  son('son'),
  daughter('daughter'),
  other('other');

  FamilyRelation(this.code);

  @override
  final String code;
}

/// The details of a family member that the user enters.
class FamilyMemberDraft extends Equatable {
  const FamilyMemberDraft({required this.name, required this.relation});

  final String name;
  final FamilyRelation relation;

  @override
  List<Object?> get props => [name, relation];
}

/// Someone whose income and expenses the user manages.
class FamilyMember extends FamilyMemberDraft {
  const FamilyMember({
    required this.id,
    required super.name,
    required super.relation,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;

  @override
  List<Object?> get props => [
    ...super.props,
    id,
    isActive,
    createdAt,
    updatedAt,
  ];
}

/// Income and expenses of one person over a period.
class MemberTotals extends Equatable {
  const MemberTotals({
    required this.member,
    required this.incomeMinor,
    required this.expenseMinor,
  });

  /// `null` for the user.
  final FamilyMember? member;
  final int incomeMinor;
  final int expenseMinor;

  String get id => member?.id ?? selfMemberId;
  String get name => member?.name ?? selfMemberName;
  int get netMinor => incomeMinor - expenseMinor;
  bool get isEmpty => incomeMinor == 0 && expenseMinor == 0;

  @override
  List<Object?> get props => [member, incomeMinor, expenseMinor];
}

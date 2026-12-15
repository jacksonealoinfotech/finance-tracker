import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/features/family/presentation/family_labels.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:flutter/material.dart';

/// Dropdown for choosing who something belongs to: the user or a member.
/// Leave it out when there are no [members].
class MemberField extends StatelessWidget {
  const MemberField({
    required this.members,
    required this.value,
    required this.onChanged,
    super.key,
    this.label = 'Family member',
  });

  final List<FamilyMember> members;

  /// `null` for the user.
  final String? value;
  final ValueChanged<String?> onChanged;
  final String label;

  @override
  Widget build(BuildContext context) {
    final byId = {for (final member in members) member.id: member};

    return ChoiceField(
      label: label,
      icon: Icons.people_outline_rounded,
      initialValue: value ?? selfMemberId,
      options: [selfMemberId, ...byId.keys],
      labelOf: (id) => byId[id]?.name ?? selfMemberName,
      iconOf: (id) => byId[id]?.relation.icon ?? Icons.account_circle_outlined,
      onChanged: (id) => onChanged(id == selfMemberId ? null : id),
    );
  }
}

extension SelectableMembers on List<FamilyMember> {
  /// Those that a form offers. Hidden ones stay available to the record that
  /// uses them.
  List<FamilyMember> selectable(String? usedId) => [
    for (final member in this)
      if (member.isActive || member.id == usedId) member,
  ];
}

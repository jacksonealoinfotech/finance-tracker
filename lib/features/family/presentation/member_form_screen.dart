import 'package:finanace_tracker/core/di/injection.dart';
import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:finanace_tracker/features/family/presentation/bloc/member_form_cubit.dart';
import 'package:finanace_tracker/features/family/presentation/family_labels.dart';
import 'package:finanace_tracker/features/shared/presentation/app_form.dart';
import 'package:finanace_tracker/features/shared/presentation/app_page.dart';
import 'package:finanace_tracker/features/shared/presentation/load_cubit.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Adds a family member, or edits the one with [memberId].
class MemberFormScreen extends StatelessWidget {
  const MemberFormScreen({super.key, this.memberId});

  final String? memberId;

  @override
  Widget build(BuildContext context) {
    return AppPage(
      title: memberId == null ? 'Add family member' : 'Edit family member',
      body: BlocProvider<MemberFormCubit>(
        create: (_) => getIt<MemberFormCubit>(param1: memberId),
        child: LoadView<MemberFormCubit, FamilyMember?>(
          builder: (_, member) => _MemberForm(member: member),
        ),
      ),
    );
  }
}

class _MemberForm extends StatefulWidget {
  const _MemberForm({required this.member});

  final FamilyMember? member;

  @override
  State<_MemberForm> createState() => _MemberFormState();
}

class _MemberFormState extends State<_MemberForm> {
  late final _name = TextEditingController(text: widget.member?.name);
  late FamilyRelation? _relation = widget.member?.relation;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Suggests the relation as the name, unless the user typed one.
  void _choose(FamilyRelation relation) {
    final isSuggestion = _name.text.isEmpty || _name.text == _relation?.label;
    if (isSuggestion) {
      _name.text = relation == FamilyRelation.other ? '' : relation.label;
    }
    _relation = relation;
  }

  @override
  Widget build(BuildContext context) {
    return AppForm(
      successMessage: widget.member == null
          ? 'Family member added'
          : 'Changes saved',
      onSubmit: () => context.read<MemberFormCubit>().save(
        FamilyMemberDraft(name: _name.text, relation: _relation!),
      ),
      children: [
        ChoiceField(
          label: 'Relation',
          icon: Icons.people_outline_rounded,
          initialValue: _relation?.name,
          options: [
            for (final relation in FamilyRelation.values) relation.name,
          ],
          labelOf: (name) => FamilyRelation.values.byName(name).label,
          iconOf: (name) => FamilyRelation.values.byName(name).icon,
          onChanged: (name) => _choose(FamilyRelation.values.byName(name!)),
        ),
        NameField(
          label: 'Name',
          controller: _name,
          icon: Icons.person_outline_rounded,
        ),
      ],
    );
  }
}

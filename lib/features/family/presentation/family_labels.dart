import 'package:finanace_tracker/features/family/domain/entities/family_member.dart';
import 'package:flutter/material.dart';

extension FamilyRelationLabel on FamilyRelation {
  String get label => switch (this) {
    FamilyRelation.mother => 'Mom',
    FamilyRelation.father => 'Dad',
    FamilyRelation.brother => 'Brother',
    FamilyRelation.sister => 'Sister',
    FamilyRelation.wife => 'Wife',
    FamilyRelation.husband => 'Husband',
    FamilyRelation.son => 'Son',
    FamilyRelation.daughter => 'Daughter',
    FamilyRelation.other => 'Other',
  };

  IconData get icon => switch (this) {
    FamilyRelation.mother ||
    FamilyRelation.sister ||
    FamilyRelation.wife => Icons.woman_rounded,
    FamilyRelation.father ||
    FamilyRelation.brother ||
    FamilyRelation.husband => Icons.man_rounded,
    FamilyRelation.son => Icons.boy_rounded,
    FamilyRelation.daughter => Icons.girl_rounded,
    FamilyRelation.other => Icons.person_outline_rounded,
  };
}

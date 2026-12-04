class PigProfileAction {
  const PigProfileAction({
    required this.label,
    required this.recordType,
    this.femaleOnly = false,
    this.maleOnly = false,
  });

  final String label;
  final String recordType;
  final bool femaleOnly;
  final bool maleOnly;

  String get healthRecordType =>
      recordType == 'health' ? 'treatment' : recordType;
}

const pigProfileActions = [
  PigProfileAction(label: 'Treated', recordType: 'treatment'),
  PigProfileAction(label: 'Weaned', recordType: 'lifecycle'),
  PigProfileAction(
    label: 'Gives birth',
    recordType: 'lifecycle',
    femaleOnly: true,
  ),
  PigProfileAction(label: 'Dry off', recordType: 'lifecycle', femaleOnly: true),
  PigProfileAction(
    label: 'Insemination',
    recordType: 'lifecycle',
    femaleOnly: true,
  ),
  PigProfileAction(label: 'Hoof Cutting', recordType: 'health'),
  PigProfileAction(
    label: 'Pregnant',
    recordType: 'lifecycle',
    femaleOnly: true,
  ),
  PigProfileAction(label: 'Aborted', recordType: 'lifecycle', femaleOnly: true),
  PigProfileAction(label: 'Castrated', recordType: 'lifecycle', maleOnly: true),
  PigProfileAction(label: 'Vaccinated', recordType: 'vaccination'),
  PigProfileAction(label: 'Deworming', recordType: 'deworming'),
];

List<PigProfileAction> pigProfileActionsForSex(String sex) => pigProfileActions
    .where(
      (action) =>
          (!action.femaleOnly || sex == 'female') &&
          (!action.maleOnly || sex == 'male'),
    )
    .toList(growable: false);

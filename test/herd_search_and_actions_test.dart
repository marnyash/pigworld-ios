import 'package:flutter_test/flutter_test.dart';
import 'package:proj/features/herd/domain/entities/animal.dart';
import 'package:proj/features/herd/domain/pig_profile_action.dart';

void main() {
  test('herd search includes tag, name, status, and other profile details', () {
    final animal = Animal(
      id: '17',
      tag: 'PW-17',
      type: 'sow',
      sex: 'female',
      status: 'active',
      name: 'Rosie',
      weightKg: 84,
      notes: 'Needs extra feed',
    );

    expect(animal.matchesSearch('pw-17'), isTrue);
    expect(animal.matchesSearch('rosie'), isTrue);
    expect(animal.matchesSearch('active'), isTrue);
    expect(animal.matchesSearch('84'), isTrue);
    expect(animal.matchesSearch('extra feed'), isTrue);
    expect(animal.matchesSearch('missing'), isFalse);
  });

  test('female actions include only female reproductive actions', () {
    final labels = pigProfileActionsForSex(
      'female',
    ).map((action) => action.label).toList();

    expect(labels, [
      'Treated',
      'Weaned',
      'Gives birth',
      'Dry off',
      'Insemination',
      'Hoof Cutting',
      'Pregnant',
      'Aborted',
      'Vaccinated',
      'Deworming',
    ]);
  });

  test('male actions include castration and exclude female-only events', () {
    final labels = pigProfileActionsForSex(
      'male',
    ).map((action) => action.label).toList();

    expect(labels, [
      'Treated',
      'Weaned',
      'Hoof Cutting',
      'Castrated',
      'Vaccinated',
      'Deworming',
    ]);
  });
}

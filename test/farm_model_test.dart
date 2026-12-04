import 'package:flutter_test/flutter_test.dart';
import 'package:proj/features/auth/data/models/farm_model.dart';

void main() {
  test('parses male and female farm counts', () {
    final farm = FarmModel.fromJson({
      'id': 1,
      'name': 'Test Farm',
      'male_pig_count': 4,
      'female_pig_count': 12,
    });

    expect(farm.malePigCount, 4);
    expect(farm.femalePigCount, 12);
    expect(farm.registeredHerdCount, 16);
  });

  group('FarmModel subscription plan parsing', () {
    test('parses a subscription plan code string', () {
      final farm = FarmModel.fromJson({
        'id': 1,
        'name': 'Test Farm',
        'subscription_plan': 'starter',
      });

      expect(farm.subscriptionPlan, 'starter');
    });

    test('parses a subscription plan relationship object', () {
      final farm = FarmModel.fromJson({
        'id': 1,
        'name': 'Test Farm',
        'subscription_plan': {'code': 'growth'},
      });

      expect(farm.subscriptionPlan, 'growth');
    });

    test('parses a nested subscription relationship', () {
      final farm = FarmModel.fromJson({
        'id': 1,
        'name': 'Test Farm',
        'subscription': {
          'plan': {'plan_code': 'enterprise'},
        },
      });

      expect(farm.subscriptionPlan, 'enterprise');
    });
  });
}

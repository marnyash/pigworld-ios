import 'package:flutter_test/flutter_test.dart';
import 'package:proj/core/utils/date_utils.dart';
import 'package:proj/features/breeding/data/models/pregnancy_model.dart';
import 'package:proj/features/health/domain/entities/health_record.dart';
import 'package:proj/features/herd/domain/entities/animal.dart';

void main() {
  group('parseApiDate', () {
    test(
      'parses ISO, timestamp, and day-first dates without shifting days',
      () {
        expect(parseApiDate('2026-12-02'), DateTime(2026, 12, 2));
        expect(parseApiDate('2026-12-02T00:00:00.000Z'), DateTime(2026, 12, 2));
        expect(
          parseApiDate('2026-12-02T23:30:00-05:00'),
          DateTime(2026, 12, 2),
        );
        expect(parseApiDate('2/12/2026'), DateTime(2026, 12, 2));
        expect(parseApiDate('02-12-2026'), DateTime(2026, 12, 2));
        expect(parseApiDate('2026.12.02'), DateTime(2026, 12, 2));
      },
    );

    test('rejects invalid dates instead of normalizing them', () {
      expect(parseApiDate('31/02/2026'), isNull);
      expect(parseApiDate('2026-12-02Tinvalid'), isNull);
      expect(parseApiDate('not a date'), isNull);
      expect(parseApiDate(null), isNull);
    });
  });

  group('PregnancyModel date parsing', () {
    test('parses day-first API dates', () {
      final pregnancy = PregnancyModel.fromJson({
        'id': 1,
        'sow_id': 2,
        'mating_date': '02/12/2026',
        'expected_farrowing_date': '26/03/2027',
        'confirmation_date': '20/12/2026',
        'status': 'confirmed',
      });

      expect(pregnancy.matingDate, DateTime(2026, 12, 2));
      expect(pregnancy.confirmationDate, DateTime(2026, 12, 20));
      expect(pregnancy.expectedFarrowingDate, DateTime(2027, 3, 26));
    });

    test('derives a missing due date from mating date', () {
      final pregnancy = PregnancyModel.fromJson({
        'id': 1,
        'sow_id': 2,
        'mating_date': '2026-12-02',
        'status': 'suspected',
      });

      expect(pregnancy.expectedFarrowingDate, DateTime(2027, 3, 26));
    });

    test('supports the expected_farrowing API alias', () {
      final pregnancy = PregnancyModel.fromJson({
        'id': 1,
        'sow_id': 2,
        'mating_date': '2026-12-02',
        'expected_farrowing': '26/03/2027',
      });

      expect(pregnancy.expectedFarrowingDate, DateTime(2027, 3, 26));
    });

    test('rejects a malformed required mating date', () {
      expect(
        () => PregnancyModel.fromJson({
          'id': 1,
          'sow_id': 2,
          'mating_date': '31/02/2026',
          'expected_farrowing_date': '2027-03-26',
        }),
        throwsFormatException,
      );
    });
  });

  test('animal and health record dates accept day-first API values', () {
    final animal = Animal.fromJson({
      'id': 1,
      'tag': 'PIG-1',
      'type': 'sow',
      'sex': 'female',
      'status': 'active',
      'birth_date': '02/12/2024',
      'last_dewormed_at': '15/11/2026',
      'last_vaccinated_at': '2026-12-01',
    });
    final healthRecord = HealthRecord.fromJson({
      'id': 1,
      'farm_id': 1,
      'pig_id': 1,
      'type': 'treatment',
      'status': 'healthy',
      'symptoms': [],
      'visit_date': '02/12/2026',
      'attachment_urls': [],
    });

    expect(animal.birthDate, DateTime(2024, 12, 2));
    expect(animal.lastDewormedAt, DateTime(2026, 11, 15));
    expect(animal.lastVaccinatedAt, DateTime(2026, 12, 1));
    expect(healthRecord.visitDate, DateTime(2026, 12, 2));
    expect(healthRecord.createdAt, DateTime(2026, 12, 2));
    expect(healthRecord.updatedAt, DateTime(2026, 12, 2));
  });
}

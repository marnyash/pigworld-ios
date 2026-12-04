import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proj/features/breeding/domain/entities/pregnancy.dart';
import 'package:proj/features/breeding/presentation/pages/breeding_page.dart';
import 'package:proj/features/breeding/presentation/providers/pregnancy_provider.dart';
import 'package:proj/features/herd/domain/entities/animal.dart';
import 'package:proj/features/herd/presentation/providers/herd_provider.dart';

void main() {
  testWidgets(
    'insemination calendar shows saved records and pig status grids',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final matingDate = DateTime.now();
      final animals = [
        _animal('pig-1', 'Sow One', isPregnant: true),
        _animal('pig-2', 'Sow Two'),
        _animal('pig-3', 'Sow Three', isPregnant: true),
      ];
      final pregnancies = [
        Pregnancy(
          id: 'pregnancy-1',
          sowId: 'pig-1',
          sowTag: 'Sow One',
          matingDate: matingDate,
          expectedFarrowingDate: matingDate.add(const Duration(days: 114)),
          status: 'confirmed',
          confirmationDate: matingDate,
        ),
        Pregnancy(
          id: 'pregnancy-2',
          sowId: 'pig-2',
          sowTag: 'Sow Two',
          matingDate: matingDate,
          expectedFarrowingDate: matingDate.add(const Duration(days: 114)),
          status: 'suspected',
        ),
      ];

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            herdProvider.overrideWith(() => _TestHerdNotifier(animals)),
            pregnancyProvider.overrideWith(
              () => _TestPregnancyNotifier(pregnancies),
            ),
          ],
          child: const MaterialApp(home: BreedingPage()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Insemination calendar'), findsOneWidget);
      expect(find.text('Pregnant'), findsWidgets);
      expect(find.text('Due soon'), findsOneWidget);
      expect(find.text('Inseminated'), findsWidgets);
      expect(find.text('Sow One · Pig ID pig-1'), findsWidgets);

      await tester.drag(find.byType(ListView).first, const Offset(0, -1600));
      await tester.pumpAndSettle();

      expect(find.text('Herd status'), findsOneWidget);
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('calendar-pig-count-pregnant')),
            )
            .data,
        '2',
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const ValueKey('calendar-pig-count-inseminated')),
            )
            .data,
        '2',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('calendar-pig-count-both')))
            .data,
        '1',
      );
      expect(find.text('Sow One'), findsOneWidget);
      expect(find.text('Sow Two'), findsNothing);
      await tester.tap(find.text('Both'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('breeding-pig-status-pages')),
        findsOneWidget,
      );
      expect(find.text('Sow One'), findsOneWidget);
      expect(find.text('Sow Two'), findsNothing);
    },
  );
}

Animal _animal(String id, String name, {bool isPregnant = false}) => Animal(
  id: id,
  tag: id.toUpperCase(),
  name: name,
  type: 'sow',
  sex: 'female',
  status: 'active',
  isPregnant: isPregnant,
);

class _TestHerdNotifier extends HerdNotifier {
  _TestHerdNotifier(this.animals);

  final List<Animal> animals;

  @override
  Future<List<Animal>> build() async => animals;
}

class _TestPregnancyNotifier extends PregnancyNotifier {
  _TestPregnancyNotifier(this.pregnancies);

  final List<Pregnancy> pregnancies;

  @override
  Future<List<Pregnancy>> build() async => pregnancies;
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:proj/features/breeding/domain/entities/pregnancy.dart';
import 'package:proj/features/breeding/presentation/pages/pregnancy_page.dart';
import 'package:proj/features/breeding/presentation/providers/pregnancy_provider.dart';
import 'package:proj/features/herd/domain/entities/animal.dart';
import 'package:proj/features/herd/presentation/providers/herd_provider.dart';

void main() {
  testWidgets('insemination pig grid filters pregnant, inseminated, and both', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1800);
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
      _pregnancy('pregnancy-1', 'pig-1', matingDate),
      _pregnancy('pregnancy-2', 'pig-2', matingDate),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          herdProvider.overrideWith(() => _TestHerdNotifier(animals)),
          pregnancyProvider.overrideWith(
            () => _TestPregnancyNotifier(pregnancies),
          ),
        ],
        child: const MaterialApp(home: PregnancyPage()),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('pig-status-label-pregnant')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('pig-status-label-inseminated')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('pig-status-label-both')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('pig-status-count-pregnant')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('pig-status-count-inseminated')),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('pig-status-count-both')), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('pig-status-count-pregnant')))
          .data,
      '2',
    );
    expect(
      tester
          .widget<Text>(
            find.byKey(const ValueKey('pig-status-count-inseminated')),
          )
          .data,
      '2',
    );
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('pig-status-count-both')))
          .data,
      '1',
    );
    expect(find.text('Sow One'), findsOneWidget);
    expect(find.text('Sow Three'), findsOneWidget);
    expect(find.text('Sow Two'), findsNothing);
    expect(find.textContaining('days until farrowing'), findsWidgets);

    await tester.tap(
      find.byKey(const ValueKey('pig-status-label-inseminated')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sow One'), findsOneWidget);
    expect(find.text('Sow Two'), findsOneWidget);
    expect(find.text('Sow Three'), findsNothing);

    await tester.drag(
      find.byKey(const ValueKey('insemination-pig-status-pages')),
      const Offset(-900, 0),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('pig-status-label-both')), findsOneWidget);
    expect(find.text('Sow One'), findsOneWidget);
    expect(find.text('Sow Two'), findsNothing);
    expect(find.text('Sow Three'), findsNothing);
  });

  test('pregnancy countdown is derived from expected farrowing date', () {
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final pregnancy = Pregnancy(
      id: 'pregnancy-countdown',
      sowId: 'pig-countdown',
      matingDate: todayDate.subtract(const Duration(days: 100)),
      expectedFarrowingDate: todayDate.add(const Duration(days: 14)),
      status: 'confirmed',
    );

    expect(pregnancy.daysUntilExpectedFarrowing, 14);
    expect(pregnancy.isDueSoon, isTrue);
    expect(pregnancy.isOverdue, isFalse);
  });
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

Pregnancy _pregnancy(String id, String sowId, DateTime matingDate) => Pregnancy(
  id: id,
  sowId: sowId,
  matingDate: matingDate,
  expectedFarrowingDate: matingDate.add(const Duration(days: 114)),
  status: 'suspected',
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

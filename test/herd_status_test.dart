import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:proj/features/auth/domain/entities/farm.dart';
import 'package:proj/features/auth/domain/entities/session.dart';
import 'package:proj/features/auth/domain/entities/user.dart';
import 'package:proj/features/auth/presentation/providers/auth_provider.dart';
import 'package:proj/features/herd/data/herd_api.dart';
import 'package:proj/features/herd/domain/entities/animal.dart';
import 'package:proj/features/herd/domain/pig_profile_action.dart';
import 'package:proj/features/herd/presentation/pages/herd_page.dart';
import 'package:proj/features/herd/presentation/pages/pig_profile_details_page.dart';
import 'package:proj/features/herd/presentation/providers/herd_provider.dart';
import 'package:proj/features/health/domain/entities/health_record.dart';
import 'package:proj/features/health/presentation/providers/health_providers.dart';
import 'package:proj/features/breeding/domain/entities/pregnancy.dart';
import 'package:proj/features/breeding/presentation/providers/pregnancy_provider.dart';
import 'package:proj/l10n/generated/app_localizations.dart';
import 'package:proj/security/authorization/roles.dart';

void main() {
  testWidgets('pig profile page shows photo fallback and key profile fields', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthRecordsProvider.overrideWith(_TestHealthRecordsNotifier.new),
          pregnancyProvider.overrideWith(_TestPregnancyNotifier.new),
        ],
        child: MaterialApp(
          home: PigProfileDetailsPage(
            animal: Animal(
              id: 'pig-1',
              tag: 'TAG-1',
              name: 'Sow One',
              type: 'sow',
              sex: 'female',
              status: 'active',
              weightKg: 92.5,
              isPregnant: true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Sow One'), findsNWidgets(2));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Age'), findsOneWidget);
    expect(find.text('Weight'), findsOneWidget);
    expect(find.text('92.5 kg'), findsOneWidget);
    expect(find.text('Gender'), findsOneWidget);
    expect(find.text('Female'), findsOneWidget);
    expect(find.text('Pregnant'), findsWidgets);
    expect(find.byIcon(Icons.pets_outlined), findsOneWidget);
  });

  testWidgets('pig profile uses typed health records, not diagnosis keywords', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final oldTreatment = _healthRecord(
      id: 'treatment-1',
      type: 'treatment',
      visitDate: DateTime(2025, 2, 1),
    );
    final unrelatedRecord = _healthRecord(
      id: 'health-1',
      type: 'health',
      visitDate: DateTime(2025, 3, 1),
      diagnosis: 'Previously treated and pregnant',
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthRecordsProvider.overrideWith(
            () => _TestHealthRecordsNotifier([unrelatedRecord, oldTreatment]),
          ),
          pregnancyProvider.overrideWith(_TestPregnancyNotifier.new),
        ],
        child: MaterialApp(
          home: PigProfileDetailsPage(
            animal: Animal(
              id: 'pig-1',
              tag: 'TAG-1',
              type: 'sow',
              sex: 'female',
              status: 'active',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(await _profileValue(tester, 'Treated'), '01/02/2025');
    expect(await _profileValue(tester, 'Pregnant'), 'No');
    expect(
      find.byKey(const ValueKey('pig-profile-detail-Pregnancy')),
      findsNothing,
    );
  });

  testWidgets('pig profile uses pregnancy records for insemination status', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final matingDate = DateTime(2025, 2, 1);
    final confirmationDate = DateTime(2025, 2, 20);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          healthRecordsProvider.overrideWith(_TestHealthRecordsNotifier.new),
          pregnancyProvider.overrideWith(
            () => _TestPregnancyNotifier([
              Pregnancy(
                id: 'pregnancy-1',
                sowId: 'pig-1',
                matingDate: matingDate,
                confirmationDate: confirmationDate,
                expectedFarrowingDate: DateTime(2025, 5, 25),
                status: 'confirmed',
              ),
            ]),
          ),
        ],
        child: MaterialApp(
          home: PigProfileDetailsPage(
            animal: Animal(
              id: 'pig-1',
              tag: 'TAG-1',
              type: 'sow',
              sex: 'female',
              status: 'active',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(await _profileValue(tester, 'Inseminated'), '01/02/2025');
    expect(await _profileValue(tester, 'Pregnant'), 'Since 20/02/2025');
    expect(
      find.byKey(const ValueKey('pig-profile-detail-Pregnancy')),
      findsOneWidget,
    );
  });

  testWidgets('entering and saving pig details does not use disposed inputs', (
    WidgetTester tester,
  ) async {
    final api = _FakeHerdApi();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_TestAuthNotifier.new),
          herdApiProvider.overrideWithValue(api),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HerdPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Pig'));
    await tester.pumpAndSettle();

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'PIG-NEW');
    await tester.enterText(fields.at(1), '45.5');
    await tester.tap(find.text('Add pig').last);
    await tester.pumpAndSettle();

    expect(api.createdTags, ['PIG-NEW']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('add pig exposes edit health actions after saving the pig', (
    WidgetTester tester,
  ) async {
    final api = _FakeHerdApi();
    final healthNotifier = _TestHealthRecordsNotifier();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_TestAuthNotifier.new),
          herdApiProvider.overrideWithValue(api),
          pregnancyProvider.overrideWith(_TestPregnancyNotifier.new),
          healthRecordsProvider.overrideWith(() => healthNotifier),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HerdPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Pig'));
    await tester.pumpAndSettle();

    expect(find.text('Add pig details'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).first,
      'PIG-HEALTH-ACTION',
    );
    final formScrollable = find.descendant(
      of: find.byType(Form),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(
      find.text('Health Status'),
      500,
      scrollable: formScrollable.first,
    );
    expect(find.text('Health Status'), findsOneWidget);
    expect(find.text('Treated'), findsOneWidget);
    expect(find.text('Deworming'), findsOneWidget);
    await tester.ensureVisible(find.text('Hoof Cutting'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hoof Cutting'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    expect(api.createdTags, ['PIG-HEALTH-ACTION']);
    expect(healthNotifier.createdRecords, hasLength(1));
    expect(healthNotifier.createdRecords.single['type'], 'treatment');
    expect(healthNotifier.createdRecords.single['diagnosis'], 'Hoof Cutting');
    expect(find.text('Edit PIG-HEALTH-ACTION'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Pregnancy report'),
      500,
      scrollable: formScrollable.first,
    );
    expect(find.text('Pregnancy report'), findsOneWidget);
    expect(find.text('No pregnancy records for this pig yet.'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Last dewormed'),
      500,
      scrollable: formScrollable.first,
    );
    expect(find.text('Last dewormed'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Last vaccinated'),
      500,
      scrollable: formScrollable.first,
    );
    expect(find.text('Last vaccinated'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('pregnant health action saves a pregnancy record, not health data', (
    WidgetTester tester,
  ) async {
    final api = _FakeHerdApi();
    final pregnancyNotifier = _TestPregnancyNotifier();
    final healthNotifier = _TestHealthRecordsNotifier();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_TestAuthNotifier.new),
          herdApiProvider.overrideWithValue(api),
          pregnancyProvider.overrideWith(() => pregnancyNotifier),
          healthRecordsProvider.overrideWith(() => healthNotifier),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HerdPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Pig'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).first,
      'PIG-PREGNANT-ACTION',
    );

    final formScrollable = find
        .descendant(of: find.byType(Form), matching: find.byType(Scrollable))
        .first;
    final pregnantAction = find.widgetWithText(OutlinedButton, 'Pregnant');
    await tester.scrollUntilVisible(
      pregnantAction,
      500,
      scrollable: formScrollable,
    );
    await tester.tap(pregnantAction);
    await tester.pumpAndSettle();
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    expect(api.createdAnimal?.isPregnant, isTrue);
    expect(pregnancyNotifier.createdMatingDates, [todayDate]);
    expect(
      pregnancyNotifier.createdExpectedFarrowingDates,
      [todayDate.add(const Duration(days: 114))],
    );
    expect(healthNotifier.createdRecords, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('adding a pregnant pig saves its mating and due dates', (
    WidgetTester tester,
  ) async {
    final api = _FakeHerdApi();
    final pregnancyNotifier = _TestPregnancyNotifier();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authProvider.overrideWith(_TestAuthNotifier.new),
          herdApiProvider.overrideWithValue(api),
          pregnancyProvider.overrideWith(() => pregnancyNotifier),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HerdPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Pig'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'PIG-PREGNANT');

    final formScrollable = find
        .descendant(of: find.byType(Form), matching: find.byType(Scrollable))
        .first;
    await tester.scrollUntilVisible(
      find.byType(SwitchListTile),
      400,
      scrollable: formScrollable,
    );
    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();

    expect(find.text('Insemination date'), findsOneWidget);
    expect(find.text('Expected farrowing'), findsOneWidget);

    Future<void> chooseToday(String tooltip) async {
      final dateButton = find.byTooltip(tooltip);
      await tester.scrollUntilVisible(
        dateButton,
        400,
        scrollable: formScrollable,
      );
      await tester.ensureVisible(dateButton);
      await tester.pumpAndSettle();
      await tester.tap(dateButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    await chooseToday('Set insemination date');
    await chooseToday('Set birth date');
    await chooseToday('Set last dewormed date');
    await chooseToday('Set last vaccinated date');

    await tester.tap(find.text('Add pig').last);
    await tester.pumpAndSettle();

    expect(api.createdTags, ['PIG-PREGNANT']);
    final today = DateTime.now();
    expect(
      api.createdAnimal?.birthDate,
      DateTime(today.year, today.month, today.day),
    );
    expect(
      api.createdAnimal?.lastDewormedAt,
      DateTime(today.year, today.month, today.day),
    );
    expect(
      api.createdAnimal?.lastVaccinatedAt,
      DateTime(today.year, today.month, today.day),
    );
    expect(pregnancyNotifier.createdMatingDates, hasLength(1));
    expect(
      pregnancyNotifier.createdMatingDates.single,
      DateTime(today.year, today.month, today.day),
    );
    expect(pregnancyNotifier.createdStatuses, ['confirmed']);
    expect(
      pregnancyNotifier.createdExpectedFarrowingDates.single,
      pregnancyNotifier.createdMatingDates.single.add(
        const Duration(days: 114),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  test('health status choices include insemination and hoof cutting', () {
    final labels = pigProfileActionsForSex(
      'female',
    ).map((action) => action.label).toList();

    expect(labels, contains('Insemination'));
    expect(labels, contains('Hoof Cutting'));
    expect(labels, contains('Treated'));
    expect(labels, contains('Deworming'));
  });

  testWidgets('herd page does not show the herd status summary', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: HerdPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Herd status'), findsNothing);
    expect(find.text('Pregnant'), findsNothing);
    expect(find.text('Vaccinated'), findsNothing);
    expect(find.text('Registered herd'), findsNothing);
    expect(find.text('Details entered'), findsNothing);
    expect(find.text('Your animals'), findsNothing);
    expect(find.textContaining('Setup saved:'), findsNothing);
    expect(find.byType(TextField), findsOneWidget);
  });
}

class _TestAuthNotifier extends AuthNotifier {
  @override
  AsyncValue<Session?> build() => const AsyncData(
    Session(
      accessToken: 'access',
      refreshToken: 'refresh',
      user: User(
        id: 'user-1',
        name: 'Test User',
        email: 'test@example.com',
        role: UserRole.farmOwner,
      ),
      farms: [Farm(id: 'farm-1', name: 'Test Farm')],
      selectedFarm: Farm(id: 'farm-1', name: 'Test Farm'),
    ),
  );
}

class _TestHealthRecordsNotifier extends HealthRecordsNotifier {
  _TestHealthRecordsNotifier([this.records = const []]);

  final List<HealthRecord> records;
  final createdRecords = <Map<String, dynamic>>[];

  @override
  Future<List<HealthRecord>> build() async => records;

  @override
  Future<void> addRecord(Map<String, dynamic> data) async {
    createdRecords.add(data);
  }
}

class _TestPregnancyNotifier extends PregnancyNotifier {
  _TestPregnancyNotifier([this.pregnancies = const []]);

  final List<Pregnancy> pregnancies;
  final createdMatingDates = <DateTime>[];
  final createdExpectedFarrowingDates = <DateTime>[];
  final createdStatuses = <String>[];

  @override
  Future<List<Pregnancy>> build() async => pregnancies;

  @override
  Future<void> create({
    required String sowId,
    required DateTime matingDate,
    String? boarId,
    String? semenUsed,
    DateTime? confirmationDate,
    DateTime? expectedFarrowingDate,
    String status = 'suspected',
    int? expectedLitterSize,
    String? notes,
  }) async {
    createdMatingDates.add(matingDate);
    if (expectedFarrowingDate != null) {
      createdExpectedFarrowingDates.add(expectedFarrowingDate);
    }
    createdStatuses.add(status);
  }
}

HealthRecord _healthRecord({
  required String id,
  required String type,
  required DateTime visitDate,
  String status = 'healthy',
  String? diagnosis,
}) => HealthRecord(
  id: id,
  farmId: 'farm-1',
  pigId: 'pig-1',
  type: type,
  status: status,
  symptoms: const [],
  diagnosis: diagnosis,
  visitDate: visitDate,
  attachmentUrls: const [],
  createdAt: visitDate,
  updatedAt: visitDate,
);

Future<String> _profileValue(WidgetTester tester, String label) async {
  final row = find.byKey(ValueKey('pig-profile-detail-$label'));
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  return tester
      .widgetList<Text>(find.descendant(of: row, matching: find.byType(Text)))
      .last
      .data!;
}

class _FakeHerdApi extends HerdApi {
  _FakeHerdApi() : super(Dio());

  final createdTags = <String>[];
  Animal? createdAnimal;

  @override
  Future<List<Animal>> fetchAnimals(String farmId) async => [];

  @override
  Future<Animal> createAnimal({
    required String farmId,
    required String tag,
    required String type,
    required String sex,
    String? status,
    String? name,
    DateTime? birthDate,
    double? weightKg,
    bool isPregnant = false,
    DateTime? lastDewormedAt,
    DateTime? lastVaccinatedAt,
    String? notes,
    Uint8List? imageBytes,
    String? imageName,
  }) async {
    createdTags.add(tag);
    createdAnimal = Animal(
      id: 'animal-1',
      tag: tag,
      type: type,
      sex: sex,
      status: status ?? 'active',
      name: name,
      birthDate: birthDate,
      weightKg: weightKg,
      isPregnant: isPregnant,
      lastDewormedAt: lastDewormedAt,
      lastVaccinatedAt: lastVaccinatedAt,
      notes: notes,
    );
    return createdAnimal!;
  }
}

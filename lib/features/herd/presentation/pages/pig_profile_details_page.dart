import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../app/theme/app_colors.dart';
import '../../../breeding/domain/entities/pregnancy.dart';
import '../../../breeding/presentation/providers/pregnancy_provider.dart';
import '../../../health/domain/entities/health_record.dart';
import '../../../health/presentation/providers/health_providers.dart';
import '../../../reports/data/report_export_service.dart';
import '../../domain/entities/animal.dart';

class PigProfileDetailsPage extends ConsumerWidget {
  const PigProfileDetailsPage({
    required this.animal,
    this.sections = const [],
    this.growthPoints = const [],
    this.showGrowthChart = false,
    super.key,
  });

  final Animal animal;
  final List<PigProfileSection> sections;
  final List<PigGrowthPoint> growthPoints;
  final bool showGrowthChart;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final imageUrl = animal.imageUrl?.trim();
    final hasPhoto = imageUrl?.isNotEmpty == true;
    final title = animal.name?.trim().isNotEmpty == true
        ? animal.name!.trim()
        : animal.tag;
    final healthState = ref.watch(healthRecordsProvider);
    final pregnancyState = ref.watch(pregnancyProvider);
    final healthRecords =
        (healthState.valueOrNull ?? const <HealthRecord>[])
            .where((record) => record.pigId == animal.id)
            .toList()
          ..sort((a, b) => b.visitDate.compareTo(a.visitDate));
    final pregnancies =
        (pregnancyState.valueOrNull ?? const <Pregnancy>[])
            .where((record) => record.sowId == animal.id)
            .toList()
          ..sort((a, b) => b.matingDate.compareTo(a.matingDate));
    final latestPregnancy = pregnancies.firstOrNull;
    final activePregnancy = pregnancies
        .where(
          (record) => record.status != 'farrowed' && record.status != 'aborted',
        )
        .firstOrNull;
    final latestTreated = _latestHealthEvent(
      healthRecords,
      (record) => record.type.trim().toLowerCase() == 'treatment',
    );
    final latestVaccinated = _latestHealthEvent(
      healthRecords,
      (record) => record.type.trim().toLowerCase() == 'vaccination',
    );
    final latestReportedSick = _latestHealthEvent(
      healthRecords,
      (record) => const {
        'critical',
        'recovering',
      }.contains(record.status.trim().toLowerCase()),
    );
    final latestCastration = _latestHealthEvent(
      healthRecords,
      (record) =>
          record.type.trim().toLowerCase() == 'lifecycle' &&
          record.diagnosis?.trim().toLowerCase() == 'castrated',
    );
    final isFemale = animal.sex.trim().toLowerCase() == 'female';
    final isPregnant =
        animal.isPregnant ||
        const {
          'confirmed',
          'high_risk',
        }.contains(activePregnancy?.status.trim().toLowerCase());
    final pregnantSince =
        activePregnancy?.confirmationDate ?? activePregnancy?.matingDate;
    final today = DateTime.now();
    final dueDays = activePregnancy == null
        ? null
        : DateTime(
            activePregnancy.expectedFarrowingDate.year,
            activePregnancy.expectedFarrowingDate.month,
            activePregnancy.expectedFarrowingDate.day,
          ).difference(DateTime(today.year, today.month, today.day)).inDays;
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Download pig report',
            icon: const Icon(Icons.download_outlined),
            onSelected: (format) =>
                _exportReport(context, format, healthRecords, pregnancies),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'pdf', child: Text('Download PDF')),
              PopupMenuItem(value: 'xlsx', child: Text('Download Excel')),
            ],
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: AspectRatio(
              aspectRatio: 1.35,
              child: hasPhoto
                  ? Image.network(
                      imageUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _photoPlaceholder(),
                    )
                  : _photoPlaceholder(),
            ),
          ),
          const SizedBox(height: 20),
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text('Pig ID ${animal.id} · Tag ${animal.tag}'),
          const SizedBox(height: 16),
          Text(
            'Profile details',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                _ProfileDetail(
                  label: 'Age',
                  value: _ageLabel(animal.birthDate),
                ),
                const Divider(height: 1),
                _ProfileDetail(
                  label: 'Weight',
                  value: animal.weightKg == null
                      ? 'Not recorded'
                      : '${animal.weightKg} kg',
                ),
                const Divider(height: 1),
                _ProfileDetail(
                  label: 'Gender',
                  value: animal.sex.isEmpty
                      ? 'Not recorded'
                      : _titleCase(animal.sex),
                ),
                const Divider(height: 1),
                _ProfileDetail(
                  label: 'Type',
                  value: animal.type.isEmpty ? 'Pig' : _titleCase(animal.type),
                ),
                const Divider(height: 1),
                _ProfileDetail(
                  label: 'Status',
                  value: animal.status.isEmpty
                      ? 'Active'
                      : _titleCase(animal.status),
                ),
                if (isFemale && isPregnant) ...[
                  const Divider(height: 1),
                  const _ProfileDetail(label: 'Pregnancy', value: 'Pregnant'),
                ],
                if (animal.birthDate != null) ...[
                  const Divider(height: 1),
                  _ProfileDetail(
                    label: 'Date of birth',
                    value: _date(animal.birthDate!),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Text('Health Status', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Card(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                _ProfileDetail(
                  label: 'Treated',
                  value: _eventDate(latestTreated),
                ),
                const Divider(height: 1),
                _ProfileDetail(
                  label: 'Vaccinated',
                  value:
                      _eventDate(latestVaccinated) == 'Not recorded' &&
                          animal.lastVaccinatedAt != null
                      ? _date(animal.lastVaccinatedAt!)
                      : _eventDate(latestVaccinated),
                ),
                const Divider(height: 1),
                _ProfileDetail(
                  label: 'Reported sick',
                  value: _eventDate(latestReportedSick),
                ),
                if (isFemale) ...[
                  const Divider(height: 1),
                  _ProfileDetail(
                    label: 'Inseminated',
                    value: latestPregnancy != null
                        ? _date(latestPregnancy.matingDate)
                        : 'Not recorded',
                  ),
                  const Divider(height: 1),
                  _ProfileDetail(
                    label: 'Pregnant',
                    value: isPregnant
                        ? pregnantSince == null
                              ? 'Yes · date not recorded'
                              : 'Since ${_date(pregnantSince)}'
                        : 'No',
                  ),
                  const Divider(height: 1),
                  _ProfileDetail(
                    label: 'Due days',
                    value: dueDays == null
                        ? isPregnant
                              ? 'Due date not recorded'
                              : 'Not pregnant'
                        : dueDays < 0
                        ? '${-dueDays} days overdue'
                        : '$dueDays days remaining',
                  ),
                ] else ...[
                  const Divider(height: 1),
                  _ProfileDetail(
                    label: 'Castrated',
                    value: _eventDate(latestCastration),
                  ),
                ],
                if (healthState.isLoading && healthRecords.isEmpty ||
                    pregnancyState.isLoading && pregnancies.isEmpty) ...[
                  const Divider(height: 1),
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: LinearProgressIndicator(),
                  ),
                ],
              ],
            ),
          ),
          if (animal.notes?.trim().isNotEmpty == true) ...[
            const SizedBox(height: 20),
            Text('Notes', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(animal.notes!),
              ),
            ),
          ],
          if (showGrowthChart) ...[
            const SizedBox(height: 20),
            Text(
              'Growth chart',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            _PigGrowthChart(points: growthPoints),
          ],
          for (final section in sections) ...[
            const SizedBox(height: 20),
            Text(section.title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  for (
                    var index = 0;
                    index < section.details.length;
                    index++
                  ) ...[
                    if (index > 0) const Divider(height: 1),
                    _ProfileDetail(
                      label: section.details[index].label,
                      value: section.details[index].value,
                    ),
                  ],
                ],
              ),
            ),
          ],
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _photoPlaceholder() => const ColoredBox(
    color: AppColors.primaryContainer,
    child: Center(
      child: Icon(Icons.pets_outlined, size: 72, color: AppColors.deepGreen),
    ),
  );

  Future<void> _exportReport(
    BuildContext context,
    String format,
    List<HealthRecord> healthRecords,
    List<Pregnancy> pregnancies,
  ) async {
    final records = <Map<String, dynamic>>[
      for (final section in sections)
        for (final detail in section.details)
          {
            'section': section.title,
            'field': detail.label,
            'value': detail.value,
          },
      for (final point in growthPoints)
        {
          'section': 'Growth',
          'measurement_date': _date(point.date),
          'weight_kg': point.weightKg,
        },
      for (final record in healthRecords)
        {
          'section': 'Health',
          'type': record.type,
          'status': record.status,
          'visit_date': _date(record.visitDate),
          'diagnosis': record.diagnosis ?? '',
          'medication': record.medication ?? '',
          'notes': record.notes ?? '',
        },
      for (final pregnancy in pregnancies)
        {
          'section': 'Insemination',
          'status': pregnancy.status,
          'mating_date': _date(pregnancy.matingDate),
          'expected_farrowing': _date(pregnancy.expectedFarrowingDate),
          'notes': pregnancy.notes ?? '',
        },
    ];
    final data = <String, dynamic>{
      'pig_id': animal.id,
      'tag': animal.tag,
      'name': animal.name ?? '',
      'age': _ageLabel(animal.birthDate),
      'birth_date': animal.birthDate == null ? '' : _date(animal.birthDate!),
      'weight_kg': animal.weightKg ?? '',
      'gender': animal.sex,
      'type': animal.type,
      'status': animal.status,
      'pregnant': animal.isPregnant,
      'notes': animal.notes ?? '',
      'records': records,
    };

    try {
      final path = await ReportExportService().exportReport(
        reportName: 'Pig_${animal.tag}_profile',
        format: format,
        data: data,
      );
      if (!context.mounted) return;
      final renderObject = context.findRenderObject();
      final box = renderObject is RenderBox ? renderObject : null;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(path)],
          subject: 'Pig ${animal.tag} profile',
          sharePositionOrigin: box == null
              ? null
              : box.localToGlobal(Offset.zero) & box.size,
        ),
      );
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Pig report saved: $path')));
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not export pig report: $error')),
      );
    }
  }
}

class PigProfileSection {
  const PigProfileSection({required this.title, required this.details});

  final String title;
  final List<PigProfileValue> details;
}

class PigProfileValue {
  const PigProfileValue({required this.label, required this.value});

  final String label;
  final String value;
}

class PigGrowthPoint {
  const PigGrowthPoint({required this.date, required this.weightKg});

  final DateTime date;
  final double weightKg;
}

class _PigGrowthChart extends StatelessWidget {
  const _PigGrowthChart({required this.points});

  final List<PigGrowthPoint> points;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: points.isEmpty
          ? const SizedBox(
              height: 170,
              child: Center(child: Text('No growth measurements recorded.')),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${points.length} measurements'),
                const SizedBox(height: 12),
                SizedBox(
                  height: 180,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: _PigGrowthPainter(
                      points,
                      Theme.of(context).colorScheme,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${_date(points.first.date)}  —  ${_date(points.last.date)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
    ),
  );
}

class _PigGrowthPainter extends CustomPainter {
  const _PigGrowthPainter(this.points, this.colors);

  final List<PigGrowthPoint> points;
  final ColorScheme colors;

  @override
  void paint(Canvas canvas, Size size) {
    const inset = 12.0;
    final chart = Rect.fromLTWH(
      inset,
      inset,
      size.width - inset * 2,
      size.height - inset * 2,
    );
    final gridPaint = Paint()
      ..color = colors.outlineVariant
      ..strokeWidth = 1;
    for (var row = 0; row <= 3; row++) {
      final y = chart.top + chart.height * row / 3;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
    }

    final minWeight = points
        .map((point) => point.weightKg)
        .reduce((a, b) => a < b ? a : b);
    final maxWeight = points
        .map((point) => point.weightKg)
        .reduce((a, b) => a > b ? a : b);
    final range = (maxWeight - minWeight).abs();
    final safeRange = range == 0 ? 1.0 : range;
    final path = Path();
    final pointOffsets = <Offset>[];
    for (var index = 0; index < points.length; index++) {
      final x = points.length == 1
          ? chart.center.dx
          : chart.left + chart.width * index / (points.length - 1);
      final y =
          chart.bottom -
          ((points[index].weightKg - minWeight) / safeRange) * chart.height;
      final offset = Offset(x, y);
      pointOffsets.add(offset);
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = colors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final pointPaint = Paint()..color = colors.primary;
    for (final point in pointOffsets) {
      canvas.drawCircle(point, 4, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PigGrowthPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.colors != colors;
}

class _ProfileDetail extends StatelessWidget {
  const _ProfileDetail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    key: ValueKey('pig-profile-detail-$label'),
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
    child: Row(
      children: [
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        const SizedBox(width: 16),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppColors.deepGreen,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    ),
  );
}

String _ageLabel(DateTime? birthDate) {
  if (birthDate == null) return 'Not recorded';

  final now = DateTime.now();
  if (birthDate.isAfter(now)) return 'Not recorded';

  var months = (now.year - birthDate.year) * 12 + now.month - birthDate.month;
  if (now.day < birthDate.day) months--;
  if (months < 1) {
    final days = now.difference(birthDate).inDays;
    return '$days ${days == 1 ? 'day' : 'days'}';
  }

  final years = months ~/ 12;
  final remainingMonths = months % 12;
  if (years == 0) return '$months ${months == 1 ? 'month' : 'months'}';
  if (remainingMonths == 0) return '$years ${years == 1 ? 'year' : 'years'}';
  return '$years ${years == 1 ? 'year' : 'years'} $remainingMonths ${remainingMonths == 1 ? 'month' : 'months'}';
}

String _date(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';

HealthRecord? _latestHealthEvent(
  List<HealthRecord> records,
  bool Function(HealthRecord) matches,
) {
  for (final record in records) {
    if (matches(record)) return record;
  }
  return null;
}

String _eventDate(HealthRecord? record) =>
    record == null ? 'Not recorded' : _date(record.visitDate);

String _titleCase(String value) => value
    .replaceAll('_', ' ')
    .split(' ')
    .map(
      (part) =>
          part.isEmpty ? part : '${part[0].toUpperCase()}${part.substring(1)}',
    )
    .join(' ');

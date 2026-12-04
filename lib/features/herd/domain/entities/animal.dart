import '../../../../core/utils/date_utils.dart';

class Animal {
  const Animal({
    required this.id,
    required this.tag,
    required this.type,
    required this.sex,
    required this.status,
    this.name,
    this.birthDate,
    this.weightKg,
    this.isPregnant = false,
    this.lastDewormedAt,
    this.lastVaccinatedAt,
    this.notes,
    this.imageUrl,
  });

  final String id;
  final String tag;
  final String type;
  final String sex;
  final String status;
  final String? name;
  final DateTime? birthDate;
  final double? weightKg;
  final bool isPregnant;
  final DateTime? lastDewormedAt;
  final DateTime? lastVaccinatedAt;
  final String? notes;
  final String? imageUrl;

  bool matchesSearch(String query) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) return true;
    final searchable = [
      tag,
      name ?? '',
      type,
      sex,
      status,
      notes ?? '',
      weightKg?.toString() ?? '',
      birthDate?.toIso8601String() ?? '',
      lastDewormedAt?.toIso8601String() ?? '',
      lastVaccinatedAt?.toIso8601String() ?? '',
      if (isPregnant) 'pregnant',
    ].join(' ').toLowerCase();
    return searchable.contains(normalizedQuery);
  }

  factory Animal.fromJson(Map<String, dynamic> json) => Animal(
    id: '${json['id']}',
    tag: '${json['tag'] ?? ''}',
    type: '${json['type'] ?? ''}',
    sex: '${json['sex'] ?? ''}',
    status: '${json['status'] ?? 'active'}',
    name: json['name'] as String?,
    birthDate: parseApiDate(json['birth_date']),
    weightKg: (json['weight_kg'] as num?)?.toDouble(),
    isPregnant: json['is_pregnant'] as bool? ?? false,
    lastDewormedAt: parseApiDate(json['last_dewormed_at']),
    lastVaccinatedAt: parseApiDate(json['last_vaccinated_at']),
    notes: json['notes'] as String?,
    imageUrl: json['image_url'] as String?,
  );
}

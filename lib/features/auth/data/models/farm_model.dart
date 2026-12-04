import '../../domain/entities/farm.dart';

class FarmModel extends Farm {
  const FarmModel({
    required super.id,
    required super.name,
    super.location,
    super.latitude,
    super.longitude,
    super.inviteCode,
    super.motherPigCount,
    super.malePigCount,
    super.femalePigCount,
    super.registeredPigletCount,
    super.pregnantPigCount,
    super.subscriptionPlan,
  });

  factory FarmModel.fromJson(Map<String, dynamic> json) {
    final pigletGroups = json['piglet_groups'] as List<dynamic>? ?? const [];
    var registeredPigletCount = 0;
    for (final group in pigletGroups) {
      if (group is! Map) continue;
      final count = group['count'];
      if (count is num) registeredPigletCount += count.toInt();
    }
    return FarmModel(
      id: '${json['id']}',
      name: '${json['name'] ?? ''}',
      location: json['location'] as String?,
      latitude: (json['latitude'] as num?)?.toDouble(),
      longitude: (json['longitude'] as num?)?.toDouble(),
      inviteCode: json['invite_code'] as String?,
      motherPigCount: (json['mother_pig_count'] as num?)?.toInt() ?? 0,
      malePigCount: (json['male_pig_count'] as num?)?.toInt() ?? 0,
      femalePigCount: (json['female_pig_count'] as num?)?.toInt() ?? 0,
      registeredPigletCount: registeredPigletCount,
      pregnantPigCount: (json['pregnant_pig_count'] as num?)?.toInt() ?? 0,
      subscriptionPlan: _subscriptionPlanCode(
        json['subscription_plan'] ?? json['subscription'],
      ),
    );
  }

  static String? _subscriptionPlanCode(Object? value) {
    if (value is String) return value;
    if (value is! Map) return null;

    final plan = value['plan'];
    if (plan is String) return plan;
    if (plan is Map) {
      final code = plan['code'] ?? plan['plan_code'];
      if (code != null) return code.toString();
    }

    final code = value['code'] ?? value['plan_code'];
    return code?.toString();
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'location': location,
    'latitude': latitude,
    'longitude': longitude,
    'invite_code': inviteCode,
    'mother_pig_count': motherPigCount,
    'male_pig_count': malePigCount,
    'female_pig_count': femalePigCount,
    'piglet_groups': [
      if (registeredPigletCount > 0) {'count': registeredPigletCount},
    ],
    'pregnant_pig_count': pregnantPigCount,
    'subscription_plan': subscriptionPlan,
  };
}

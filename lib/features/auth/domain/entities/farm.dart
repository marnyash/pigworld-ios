class Farm {
  const Farm({
    required this.id,
    required this.name,
    this.location,
    this.latitude,
    this.longitude,
    this.inviteCode,
    this.motherPigCount = 0,
    this.malePigCount = 0,
    this.femalePigCount = 0,
    this.registeredPigletCount = 0,
    this.pregnantPigCount = 0,
    this.subscriptionPlan,
  });

  final String id;
  final String name;
  final String? location;
  final double? latitude;
  final double? longitude;
  final String? inviteCode;
  final int motherPigCount;
  final int malePigCount;
  final int femalePigCount;
  final int registeredPigletCount;
  final int pregnantPigCount;
  final String? subscriptionPlan;

  int get effectiveFemalePigCount =>
      femalePigCount > 0 ? femalePigCount : motherPigCount;

  int get registeredHerdCount =>
      malePigCount + effectiveFemalePigCount + registeredPigletCount;
}

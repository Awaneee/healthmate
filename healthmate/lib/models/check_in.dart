class CheckIn {
  final String id;
  final String patientId;
  final DateTime createdAt;
  final int cravingLevel;
  final int stressLevel;
  final int moodLevel;
  final int sleepQuality;
  final bool triggerExposure;
  final bool substanceUse;
  final String? notes;
  final List<String> triggers;

  const CheckIn({
    required this.id,
    required this.patientId,
    required this.createdAt,
    required this.cravingLevel,
    required this.stressLevel,
    required this.moodLevel,
    required this.sleepQuality,
    required this.triggerExposure,
    required this.substanceUse,
    this.notes,
    this.triggers = const [],
  });
}

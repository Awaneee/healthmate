class RecoveryProfile {
  final String id;
  final String patientId;
  final int soberDays;
  final String currentGoal;
  final bool hasAttemptedQuitBefore;
  final int numberOfPreviousRelapses;
  final bool currentlyInTreatment;
  final List<String> currentMedications;
  final List<String> commonTriggers;
  final int cravingFrequency;
  final int cravingIntensity;
  final int stressLevel;
  final int sleepQuality;
  final int moodLevel;
  final String socialSupport;
  final List<String> copingStrategies;

  const RecoveryProfile({
    required this.id,
    required this.patientId,
    required this.soberDays,
    required this.currentGoal,
    required this.hasAttemptedQuitBefore,
    required this.numberOfPreviousRelapses,
    required this.currentlyInTreatment,
    required this.currentMedications,
    required this.commonTriggers,
    required this.cravingFrequency,
    required this.cravingIntensity,
    required this.stressLevel,
    required this.sleepQuality,
    required this.moodLevel,
    required this.socialSupport,
    required this.copingStrategies,
  });

  RecoveryProfile copyWith({
    int? soberDays,
    String? currentGoal,
    int? cravingFrequency,
    int? cravingIntensity,
    int? stressLevel,
    int? sleepQuality,
    int? moodLevel,
  }) {
    return RecoveryProfile(
      id: id,
      patientId: patientId,
      soberDays: soberDays ?? this.soberDays,
      currentGoal: currentGoal ?? this.currentGoal,
      hasAttemptedQuitBefore: hasAttemptedQuitBefore,
      numberOfPreviousRelapses: numberOfPreviousRelapses,
      currentlyInTreatment: currentlyInTreatment,
      currentMedications: currentMedications,
      commonTriggers: commonTriggers,
      cravingFrequency: cravingFrequency ?? this.cravingFrequency,
      cravingIntensity: cravingIntensity ?? this.cravingIntensity,
      stressLevel: stressLevel ?? this.stressLevel,
      sleepQuality: sleepQuality ?? this.sleepQuality,
      moodLevel: moodLevel ?? this.moodLevel,
      socialSupport: socialSupport,
      copingStrategies: copingStrategies,
    );
  }
}

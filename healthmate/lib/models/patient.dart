import 'recovery_profile.dart';

class Patient {
  final String id;
  final String name;
  final int age;
  final DateTime dateOfBirth;
  final String gender;
  final double height;
  final double weight;
  final String email;
  final String? doctorId;
  final RecoveryProfile recoveryProfile;
  final SubstanceHistory substanceHistory;

  const Patient({
    required this.id,
    required this.name,
    required this.age,
    required this.dateOfBirth,
    required this.gender,
    required this.height,
    required this.weight,
    required this.email,
    this.doctorId,
    required this.recoveryProfile,
    required this.substanceHistory,
  });
}

class SubstanceHistory {
  final bool hasUsed;
  final String? substanceType;
  final List<String> otherSubstances;
  final int? ageOfFirstUse;
  final String? durationOfUse;
  final String? frequency;
  final String? routeOfAdministration;
  final DateTime? lastUseDate;

  const SubstanceHistory({
    required this.hasUsed,
    this.substanceType,
    this.otherSubstances = const [],
    this.ageOfFirstUse,
    this.durationOfUse,
    this.frequency,
    this.routeOfAdministration,
    this.lastUseDate,
  });
}

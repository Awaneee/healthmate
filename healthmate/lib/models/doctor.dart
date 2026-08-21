class Doctor {
  final String id;
  final String name;
  final String specialty;
  final String organization;
  final String email;
  final List<String> patientIds;
  final int totalPatients;
  final int requiresReview;
  final int todayRecordings;

  const Doctor({
    required this.id,
    required this.name,
    required this.specialty,
    required this.organization,
    required this.email,
    required this.patientIds,
    required this.totalPatients,
    required this.requiresReview,
    required this.todayRecordings,
  });
}

class DoctorNote {
  final String id;
  final String patientId;
  final String doctorId;
  final String content;
  final DateTime createdAt;

  const DoctorNote({
    required this.id,
    required this.patientId,
    required this.doctorId,
    required this.content,
    required this.createdAt,
  });
}

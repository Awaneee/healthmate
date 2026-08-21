enum AlertSeverity { low, medium, high, critical }

class HealthAlert {
  final String id;
  final String patientId;
  final String title;
  final String message;
  final AlertSeverity severity;
  final DateTime createdAt;
  final bool isRead;

  const HealthAlert({
    required this.id,
    required this.patientId,
    required this.title,
    required this.message,
    required this.severity,
    required this.createdAt,
    this.isRead = false,
  });
}

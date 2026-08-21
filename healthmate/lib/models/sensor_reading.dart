class SensorReading {
  final String id;
  final String patientId;
  final DateTime recordedAt;
  final double heartRate;
  final double spO2;
  final double temperature;
  final String activityLevel;
  final double eda;
  final List<double> heartRateTrend;
  final List<double> spO2Trend;
  final List<double> temperatureTrend;

  const SensorReading({
    required this.id,
    required this.patientId,
    required this.recordedAt,
    required this.heartRate,
    required this.spO2,
    required this.temperature,
    required this.activityLevel,
    required this.eda,
    required this.heartRateTrend,
    required this.spO2Trend,
    required this.temperatureTrend,
  });
}

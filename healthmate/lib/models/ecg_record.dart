class ECGRecord {
  final String id;
  final String patientId;
  final DateTime recordedAt;
  final int durationSeconds;
  final int heartRate;
  final String signalQuality;
  final List<double> waveformSamples;
  final String rhythm;
  final String interpretation;

  const ECGRecord({
    required this.id,
    required this.patientId,
    required this.recordedAt,
    required this.durationSeconds,
    required this.heartRate,
    required this.signalQuality,
    required this.waveformSamples,
    required this.rhythm,
    required this.interpretation,
  });
}

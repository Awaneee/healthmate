import 'dart:async';
import 'dart:math';
import '../sensor_repository.dart';
import '../../models/sensor_reading.dart';
import 'mock_data.dart';

class MockSensorRepository implements SensorRepository {
  final _rng = Random();

  @override
  Future<SensorReading> getLatestReading(String patientId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return MockData.latestSensorReading;
  }

  @override
  Future<List<SensorReading>> getReadingHistory(String patientId, {int limit = 20}) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return List.generate(limit, (i) => SensorReading(
      id: 'sh_$i',
      patientId: patientId,
      recordedAt: DateTime.now().subtract(Duration(minutes: i * 5)),
      heartRate: 72 + _rng.nextInt(10).toDouble(),
      spO2: 96 + _rng.nextInt(4).toDouble(),
      temperature: 36.4 + _rng.nextDouble() * 0.8,
      activityLevel: ['Low', 'Moderate', 'High'][_rng.nextInt(3)],
      eda: 1.5 + _rng.nextDouble() * 2,
      heartRateTrend: [],
      spO2Trend: [],
      temperatureTrend: [],
    ));
  }

  @override
  Stream<SensorReading> streamLiveReadings(String patientId) {
    return Stream.periodic(const Duration(seconds: 3), (i) {
      return SensorReading(
        id: 'live_$i',
        patientId: patientId,
        recordedAt: DateTime.now(),
        heartRate: 72 + _rng.nextInt(8).toDouble(),
        spO2: 97 + _rng.nextInt(3).toDouble(),
        temperature: 36.5 + _rng.nextDouble() * 0.5,
        activityLevel: 'Moderate',
        eda: 2.0 + _rng.nextDouble() * 1.5,
        heartRateTrend: List.generate(10, (_) => 70 + _rng.nextInt(10).toDouble()),
        spO2Trend: List.generate(10, (_) => 96 + _rng.nextInt(4).toDouble()),
        temperatureTrend: List.generate(10, (_) => 36.4 + _rng.nextDouble() * 0.6),
      );
    });
  }
}

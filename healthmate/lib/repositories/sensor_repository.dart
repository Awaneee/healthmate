import '../models/sensor_reading.dart';

abstract class SensorRepository {
  Future<SensorReading> getLatestReading(String patientId);
  Future<List<SensorReading>> getReadingHistory(String patientId, {int limit = 20});
  Stream<SensorReading> streamLiveReadings(String patientId);
}

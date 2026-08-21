import '../models/patient.dart';
import '../models/eeg_record.dart';
import '../models/ecg_record.dart';
import '../models/sensor_reading.dart';
import '../models/check_in.dart';
import '../models/health_alert.dart';
import '../models/doctor.dart';

abstract class PatientRepository {
  Future<Patient> getPatient(String patientId);
  Future<List<Patient>> getAllPatients();
  Future<List<EEGRecord>> getEEGRecords(String patientId);
  Future<EEGRecord> getLatestEEGRecord(String patientId);
  Future<List<ECGRecord>> getECGRecords(String patientId);
  Future<ECGRecord> getLatestECGRecord(String patientId);
  Future<SensorReading> getLatestSensorReading(String patientId);
  Future<List<CheckIn>> getCheckIns(String patientId);
  Future<CheckIn> saveCheckIn(CheckIn checkIn);
  Future<List<HealthAlert>> getHealthAlerts(String patientId);
  Future<BrainNetworkMetrics> getBrainNetworkMetrics(String patientId);
}

abstract class DoctorRepository {
  Future<Doctor> getDoctor(String doctorId);
  Future<List<DoctorNote>> getNotesForPatient(String patientId);
  Future<DoctorNote> saveNote(DoctorNote note);
}

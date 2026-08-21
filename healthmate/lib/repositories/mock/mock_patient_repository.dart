import '../patient_repository.dart';
import '../../models/patient.dart';
import '../../models/eeg_record.dart';
import '../../models/ecg_record.dart';
import '../../models/sensor_reading.dart';
import '../../models/check_in.dart';
import '../../models/health_alert.dart';
import '../../models/doctor.dart';
import 'mock_data.dart';

class MockPatientRepository implements PatientRepository {
  final List<CheckIn> _checkIns = List.from(MockData.checkIns);

  @override
  Future<Patient> getPatient(String patientId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return MockData.allPatients.firstWhere((p) => p.id == patientId,
        orElse: () => MockData.demoPatient);
  }

  @override
  Future<List<Patient>> getAllPatients() async {
    await Future.delayed(const Duration(milliseconds: 300));
    return MockData.allPatients;
  }

  @override
  Future<List<EEGRecord>> getEEGRecords(String patientId) async {
    await Future.delayed(const Duration(milliseconds: 400));
    return MockData.eegRecords.where((r) => r.patientId == patientId).toList();
  }

  @override
  Future<EEGRecord> getLatestEEGRecord(String patientId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return MockData.eegRecords.first;
  }

  @override
  Future<List<ECGRecord>> getECGRecords(String patientId) async {
    await Future.delayed(const Duration(milliseconds: 400));
    return MockData.ecgRecords.where((r) => r.patientId == patientId).toList();
  }

  @override
  Future<ECGRecord> getLatestECGRecord(String patientId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return MockData.ecgRecords.first;
  }

  @override
  Future<SensorReading> getLatestSensorReading(String patientId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return MockData.latestSensorReading;
  }

  @override
  Future<List<CheckIn>> getCheckIns(String patientId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _checkIns.where((c) => c.patientId == patientId).toList();
  }

  @override
  Future<CheckIn> saveCheckIn(CheckIn checkIn) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _checkIns.insert(0, checkIn);
    return checkIn;
  }

  @override
  Future<List<HealthAlert>> getHealthAlerts(String patientId) async {
    await Future.delayed(const Duration(milliseconds: 200));
    return MockData.healthAlerts.where((a) => a.patientId == patientId).toList();
  }

  @override
  Future<BrainNetworkMetrics> getBrainNetworkMetrics(String patientId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return MockData.brainNetworkMetrics;
  }
}

class MockDoctorRepository implements DoctorRepository {
  final List<DoctorNote> _notes = List.from(MockData.doctorNotes);

  @override
  Future<Doctor> getDoctor(String doctorId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return MockData.demoDoctor;
  }

  @override
  Future<List<DoctorNote>> getNotesForPatient(String patientId) async {
    await Future.delayed(const Duration(milliseconds: 300));
    return _notes.where((n) => n.patientId == patientId).toList();
  }

  @override
  Future<DoctorNote> saveNote(DoctorNote note) async {
    await Future.delayed(const Duration(milliseconds: 300));
    _notes.insert(0, note);
    return note;
  }
}

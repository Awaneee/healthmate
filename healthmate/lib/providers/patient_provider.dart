import 'package:flutter/foundation.dart';
import '../models/patient.dart';
import '../models/eeg_record.dart';
import '../models/ecg_record.dart';
import '../models/sensor_reading.dart';
import '../models/check_in.dart';
import '../models/health_alert.dart';
import '../repositories/patient_repository.dart';

class PatientProvider extends ChangeNotifier {
  final PatientRepository _repo;

  PatientProvider(this._repo);

  Patient? _patient;
  List<EEGRecord> _eegRecords = [];
  List<ECGRecord> _ecgRecords = [];
  SensorReading? _latestSensor;
  List<CheckIn> _checkIns = [];
  List<HealthAlert> _alerts = [];
  BrainNetworkMetrics? _networkMetrics;
  bool _isLoading = false;

  Patient? get patient => _patient;
  List<EEGRecord> get eegRecords => _eegRecords;
  List<ECGRecord> get ecgRecords => _ecgRecords;
  SensorReading? get latestSensor => _latestSensor;
  List<CheckIn> get checkIns => _checkIns;
  List<HealthAlert> get alerts => _alerts;
  BrainNetworkMetrics? get networkMetrics => _networkMetrics;
  bool get isLoading => _isLoading;

  EEGRecord? get latestEEG => _eegRecords.isNotEmpty ? _eegRecords.first : null;
  ECGRecord? get latestECG => _ecgRecords.isNotEmpty ? _ecgRecords.first : null;

  Future<void> loadPatientData(String patientId) async {
    _isLoading = true;
    notifyListeners();

    final results = await Future.wait([
      _repo.getPatient(patientId),
      _repo.getEEGRecords(patientId),
      _repo.getECGRecords(patientId),
      _repo.getLatestSensorReading(patientId),
      _repo.getCheckIns(patientId),
      _repo.getHealthAlerts(patientId),
      _repo.getBrainNetworkMetrics(patientId),
    ]);

    _patient = results[0] as Patient;
    _eegRecords = results[1] as List<EEGRecord>;
    _ecgRecords = results[2] as List<ECGRecord>;
    _latestSensor = results[3] as SensorReading;
    _checkIns = results[4] as List<CheckIn>;
    _alerts = results[5] as List<HealthAlert>;
    _networkMetrics = results[6] as BrainNetworkMetrics;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> saveCheckIn(CheckIn checkIn) async {
    final saved = await _repo.saveCheckIn(checkIn);
    _checkIns.insert(0, saved);
    notifyListeners();
  }
}

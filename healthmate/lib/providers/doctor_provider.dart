import 'package:flutter/foundation.dart';
import '../models/doctor.dart';
import '../models/patient.dart';
import '../repositories/patient_repository.dart';

class DoctorProvider extends ChangeNotifier {
  final PatientRepository _patientRepo;
  final DoctorRepository _doctorRepo;

  DoctorProvider(this._patientRepo, this._doctorRepo);

  Doctor? _doctor;
  List<Patient> _patients = [];
  final Map<String, List<DoctorNote>> _notesByPatient = {};
  bool _isLoading = false;

  Doctor? get doctor => _doctor;
  List<Patient> get patients => _patients;
  bool get isLoading => _isLoading;

  List<DoctorNote> notesForPatient(String patientId) =>
      _notesByPatient[patientId] ?? [];

  Future<void> loadDoctorData(String doctorId) async {
    _isLoading = true;
    notifyListeners();

    _doctor = await _doctorRepo.getDoctor(doctorId);
    _patients = await _patientRepo.getAllPatients();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> loadNotesForPatient(String patientId) async {
    final notes = await _doctorRepo.getNotesForPatient(patientId);
    _notesByPatient[patientId] = notes;
    notifyListeners();
  }

  Future<void> saveNote(DoctorNote note) async {
    final saved = await _doctorRepo.saveNote(note);
    _notesByPatient[note.patientId] = [saved, ...notesForPatient(note.patientId)];
    notifyListeners();
  }
}

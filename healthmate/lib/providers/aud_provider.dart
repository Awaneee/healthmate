import 'package:flutter/foundation.dart';
import '../services/aud_api_client.dart';
import '../models/aud_models.dart';

class AudProvider extends ChangeNotifier {
  final AudApiClient _client;

  AudProvider(this._client);

  AudSession? session;
  bool isLoading = false;
  String? error;
  AudHomeData? homeData;
  List<AudCheckInHistoryItem> checkInHistory = [];
  Map<String, dynamic>? monitoringData;
  List<Map<String, dynamic>> supportItems = [];
  List<Map<String, dynamic>> clinicianQueue = [];

  // Patient extended state
  Map<String, dynamic>? safetyData;
  Map<String, dynamic>? progressData;
  Map<String, dynamic>? profileData;
  Map<String, dynamic>? scheduleData;

  // Clinician extended state
  Map<String, dynamic>? clinicianOverview;
  List<Map<String, dynamic>> clinicianPatients = [];
  List<Map<String, dynamic>> clinicianEngagement = [];
  List<Map<String, dynamic>> clinicianSafetyCases = [];

  void _setLoading(bool v) {
    isLoading = v;
    notifyListeners();
  }


  Future<void> loadSessionFromClient() async {
    final s = await _client.getSession();
    session = s;
    notifyListeners();
  }

  Future<bool> signIn(String email, String password) async {
    _setLoading(true);
    error = null;
    final result = await _client.signIn(email, password);
    isLoading = false;
    if (result == null) {
      error = 'Sign-in failed. Check your credentials.';
      notifyListeners();
      return false;
    }
    session = result;
    notifyListeners();
    return true;
  }

  Future<void> signOut() async {
    await _client.signOut();
    session = null;
    auditCScore = null;
    homeData = null;
    checkInHistory = [];
    monitoringData = null;
    supportItems = [];
    clinicianQueue = [];
    safetyData = null;
    progressData = null;
    profileData = null;
    scheduleData = null;
    clinicianOverview = null;
    clinicianPatients = [];
    clinicianEngagement = [];
    clinicianSafetyCases = [];
    notifyListeners();
  }

  /// True when the patient has finished the AUDIT-C onboarding form.
  /// Treats an unreachable backend as "complete" so the user isn't trapped.
  Future<bool> isOnboardingComplete() async {
    final data = await _client.get('/api/v1/patient/onboarding');
    if (data == null) return true;
    _readAuditCScore(data);
    return data['completionStatus'] == 'COMPLETE';
  }

  /// AUDIT-C baseline (0–12) summed from the onboarding answers.
  int? auditCScore;

  Future<void> loadAuditCScore() async {
    final data = await _client.get('/api/v1/patient/onboarding');
    if (data == null) return;
    _readAuditCScore(data);
    notifyListeners();
  }

  void _readAuditCScore(Map<String, dynamic> onboarding) {
    final auditC = (onboarding['draft'] as Map<String, dynamic>?)?['auditC'] as Map<String, dynamic>?;
    if (auditC == null) return;
    var total = 0;
    for (final key in const ['frequency', 'quantity', 'heavy']) {
      final field = auditC[key];
      if (field is! Map || field['state'] != 'ANSWERED') return;
      total += (field['value'] as num).toInt();
    }
    auditCScore = total;
  }

  Future<void> selfProvision() async {
    await _client.selfProvision();
  }

  Future<void> loadHome() async {
    _setLoading(true);
    error = null;
    final data = await _client.get('/api/v1/patient/home');
    isLoading = false;
    if (data == null) {
      error = 'Failed to load home data.';
      notifyListeners();
      return;
    }
    try {
      homeData = AudHomeData.fromJson(data);
    } catch (_) {
      error = 'Failed to parse home data.';
    }
    notifyListeners();
  }

  Future<void> loadCheckInHistory() async {
    _setLoading(true);
    error = null;
    final data = await _client.get('/api/v1/patient/check-in/history');
    isLoading = false;
    if (data == null) {
      error = 'Failed to load check-in history.';
      notifyListeners();
      return;
    }
    try {
      final items = data['items'] as List<dynamic>? ?? [];
      checkInHistory = items
          .map((e) => AudCheckInHistoryItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      error = 'Failed to parse check-in history.';
    }
    notifyListeners();
  }

  Future<Map<String, dynamic>?> startCheckIn() async {
    _setLoading(true);
    error = null;
    final data = await _client.post('/api/v1/patient/check-in/start', {});
    isLoading = false;
    if (data == null) {
      error = 'Failed to start check-in.';
    }
    notifyListeners();
    return data;
  }

  Future<void> loadMonitoring() async {
    _setLoading(true);
    error = null;
    final data = await _client.get('/api/v1/patient/monitoring');
    isLoading = false;
    if (data == null) {
      error = 'Failed to load monitoring data.';
      notifyListeners();
      return;
    }
    monitoringData = data;
    notifyListeners();
  }

  Future<void> loadSupport() async {
    _setLoading(true);
    error = null;
    final data = await _client.get('/api/v1/patient/support');
    isLoading = false;
    if (data == null) {
      error = 'Failed to load support resources.';
      notifyListeners();
      return;
    }
    try {
      // PatientSupportResponseSchema: { primary, secondary, availableFollowup, ... }
      final primary = data['primary'] as Map<String, dynamic>?;
      final secondary = data['secondary'] as Map<String, dynamic>?;
      final followup = (data['availableFollowup'] as List<dynamic>?)
              ?.map((e) => e as Map<String, dynamic>)
              .toList() ??
          [];
      supportItems = [
        if (primary != null) primary,
        if (secondary != null) secondary,
        ...followup,
      ];
    } catch (_) {
      supportItems = [];
    }
    notifyListeners();
  }

  Future<void> loadClinicianQueue() async {
    _setLoading(true);
    error = null;
    final data = await _client.get('/api/v1/clinician/review-queue');
    isLoading = false;
    if (data == null) {
      error = 'Failed to load review queue.';
      notifyListeners();
      return;
    }
    try {
      final items = data['items'] as List<dynamic>? ??
          data['queue'] as List<dynamic>? ??
          (data.values.first is List ? data.values.first as List<dynamic> : <dynamic>[]);
      clinicianQueue = items.map((e) => e as Map<String, dynamic>).toList();
    } catch (_) {
      clinicianQueue = [];
    }
    notifyListeners();
  }

  Future<void> loadSafety() async {
    _setLoading(true);
    error = null;
    final data = await _client.get('/api/v1/patient/safety');
    isLoading = false;
    if (data == null) {
      error = 'Failed to load safety data.';
      notifyListeners();
      return;
    }
    safetyData = data;
    notifyListeners();
  }

  Future<void> loadProgress() async {
    _setLoading(true);
    error = null;
    final data = await _client.get('/api/v1/patient/progress');
    isLoading = false;
    if (data == null) {
      error = 'Failed to load progress data.';
      notifyListeners();
      return;
    }
    progressData = data;
    notifyListeners();
  }

  Future<void> loadProfile() async {
    _setLoading(true);
    error = null;
    final data = await _client.get('/api/v1/patient/profile');
    isLoading = false;
    if (data == null) {
      error = 'Failed to load profile.';
      notifyListeners();
      return;
    }
    profileData = data;
    notifyListeners();
  }

  Future<void> loadSchedule() async {
    _setLoading(true);
    error = null;
    final data = await _client.get('/api/v1/patient/schedule');
    isLoading = false;
    if (data == null) {
      error = 'Failed to load schedule.';
      notifyListeners();
      return;
    }
    scheduleData = data;
    notifyListeners();
  }

  Future<void> loadClinicianOverview() async {
    _setLoading(true);
    error = null;
    final data = await _client.get('/api/v1/clinician/overview');
    isLoading = false;
    if (data == null) {
      error = 'Failed to load clinician overview.';
      notifyListeners();
      return;
    }
    clinicianOverview = data;
    notifyListeners();
  }

  Future<void> loadClinicianPatients() async {
    _setLoading(true);
    error = null;
    final data = await _client.get('/api/v1/clinician/patients');
    isLoading = false;
    if (data == null) {
      error = 'Failed to load patients.';
      notifyListeners();
      return;
    }
    try {
      final items = data['patients'] as List<dynamic>? ??
          data['items'] as List<dynamic>? ??
          (data.values.first is List ? data.values.first as List<dynamic> : <dynamic>[]);
      clinicianPatients = items.map((e) => e as Map<String, dynamic>).toList();
    } catch (_) {
      clinicianPatients = [];
    }
    notifyListeners();
  }

  Future<void> loadClinicianEngagement() async {
    _setLoading(true);
    error = null;
    final data = await _client.get('/api/v1/clinician/engagement');
    isLoading = false;
    if (data == null) {
      error = 'Failed to load engagement data.';
      notifyListeners();
      return;
    }
    try {
      final items = data['cases'] as List<dynamic>? ??
          data['items'] as List<dynamic>? ??
          (data.values.first is List ? data.values.first as List<dynamic> : <dynamic>[]);
      clinicianEngagement = items.map((e) => e as Map<String, dynamic>).toList();
    } catch (_) {
      clinicianEngagement = [];
    }
    notifyListeners();
  }

  Future<void> loadClinicianSafetyCases() async {
    _setLoading(true);
    error = null;
    final data = await _client.get('/api/v1/clinician/safety-cases');
    isLoading = false;
    if (data == null) {
      error = 'Failed to load safety cases.';
      notifyListeners();
      return;
    }
    try {
      final items = data['cases'] as List<dynamic>? ??
          data['items'] as List<dynamic>? ??
          (data.values.first is List ? data.values.first as List<dynamic> : <dynamic>[]);
      clinicianSafetyCases = items.map((e) => e as Map<String, dynamic>).toList();
    } catch (_) {
      clinicianSafetyCases = [];
    }
    notifyListeners();
  }
}

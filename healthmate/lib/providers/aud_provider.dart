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

  void _setLoading(bool v) {
    isLoading = v;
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
    homeData = null;
    checkInHistory = [];
    monitoringData = null;
    supportItems = [];
    clinicianQueue = [];
    notifyListeners();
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
      final items = data['items'] as List<dynamic>? ??
          data['resources'] as List<dynamic>? ??
          (data.values.first is List ? data.values.first as List<dynamic> : <dynamic>[]);
      supportItems = items.map((e) => e as Map<String, dynamic>).toList();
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
}

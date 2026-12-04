import 'package:flutter/foundation.dart';
import '../services/auth_service.dart';
// ignore: unused_import
import '../services/aud_api_client.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService;

  AuthProvider(this._authService);

  AuthUser? get currentUser => _authService.currentUser;
  bool get isLoggedIn => _authService.currentUser != null;
  bool get isDoctor => _authService.currentUser?.role == UserRole.clinician ||
      _authService.currentUser?.role == UserRole.doctor;
  bool get isPatient => _authService.currentUser?.role == UserRole.patient;
  bool get isClinician => _authService.currentUser?.role == UserRole.clinician;
  bool get isAdmin => _authService.currentUser?.role == UserRole.admin;

  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    final user = await _authService.login(email, password);

    _isLoading = false;
    if (user == null) {
      final detail = (_authService as BetterAuthService).lastLoginError;
      _error = detail ?? 'Invalid email or password.';
    }
    notifyListeners();
    return user != null;
  }

  Future<bool> restoreSession() async {
    final service = _authService;
    if (service is! BetterAuthService) return false;
    final user = await service.restoreSession();
    notifyListeners();
    return user != null;
  }

  Future<void> logout() async {
    await _authService.logout();
    notifyListeners();
  }
}

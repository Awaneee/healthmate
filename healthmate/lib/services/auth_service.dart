import '../core/constants/app_constants.dart';

enum UserRole { patient, doctor }

class AuthUser {
  final String id;
  final String email;
  final UserRole role;

  const AuthUser({required this.id, required this.email, required this.role});
}

abstract class AuthService {
  Future<AuthUser?> login(String email, String password);
  Future<void> logout();
  AuthUser? get currentUser;
}

class MockAuthService implements AuthService {
  AuthUser? _currentUser;

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Future<AuthUser?> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 600));
    if (password != demoPassword) return null;
    if (email == demoPatientEmail) {
      _currentUser = const AuthUser(id: 'p001', email: demoPatientEmail, role: UserRole.patient);
      return _currentUser;
    }
    if (email == demoDoctorEmail) {
      _currentUser = const AuthUser(id: 'd001', email: demoDoctorEmail, role: UserRole.doctor);
      return _currentUser;
    }
    return null;
  }

  @override
  Future<void> logout() async {
    _currentUser = null;
  }
}

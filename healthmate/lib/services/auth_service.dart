import 'aud_api_client.dart';

enum UserRole { patient, doctor, clinician, admin }

class AuthUser {
  final String id;
  final String email;
  final String name;
  final UserRole role;

  const AuthUser({required this.id, required this.email, required this.name, required this.role});
}

abstract class AuthService {
  Future<AuthUser?> login(String email, String password);
  Future<void> logout();
  AuthUser? get currentUser;
}

class BetterAuthService implements AuthService {
  final AudApiClient _client;
  AuthUser? _currentUser;
  String? lastLoginError;

  BetterAuthService(this._client);

  @override
  AuthUser? get currentUser => _currentUser;

  @override
  Future<AuthUser?> login(String email, String password) async {
    lastLoginError = null;
    final session = await _client.signIn(email, password);
    lastLoginError = _client.lastSignInError;
    if (session == null) return null;

    final workspace = session.roles.isNotEmpty ? session.roles.first.workspace : '';
    UserRole role;
    switch (workspace.toUpperCase()) {
      case 'CLINICIAN':
        role = UserRole.clinician;
      case 'ADMIN':
        role = UserRole.admin;
      default:
        role = UserRole.patient;
    }

    _currentUser = AuthUser(
      id: session.user.id,
      email: session.user.email,
      name: session.user.name,
      role: role,
    );
    return _currentUser;
  }

  @override
  Future<void> logout() async {
    await _client.signOut();
    _currentUser = null;
  }
}

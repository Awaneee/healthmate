import 'aud_api_client.dart';
import '../models/aud_models.dart';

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
    return _setUserFromSession(session);
  }

  /// Rehydrates the signed-in user from an existing session cookie/token.
  Future<AuthUser?> restoreSession() async {
    final session = await _client.getSession();
    if (session == null) return null;
    return _setUserFromSession(session);
  }

  AuthUser _setUserFromSession(AudSession session) {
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

    final user = AuthUser(
      id: session.user.id,
      email: session.user.email,
      name: session.user.name,
      role: role,
    );
    _currentUser = user;
    return user;
  }

  @override
  Future<void> logout() async {
    await _client.signOut();
    _currentUser = null;
  }
}

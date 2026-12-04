import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../core/constants/app_constants.dart';
import '../models/aud_models.dart';

String get _audBase => audBaseUrl;
const String _cookieKey = 'aud_session_token';
const String _cookieName = 'better-auth.session_token';

class AudApiClient {
  static final AudApiClient _instance = AudApiClient._internal();
  factory AudApiClient() => _instance;
  AudApiClient._internal();

  SharedPreferences? _prefs;
  String? _sessionToken;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _sessionToken = _prefs?.getString(_cookieKey);
  }

  Future<void> _saveToken(String token) async {
    _sessionToken = token;
    await _prefs?.setString(_cookieKey, token);
  }

  Future<void> _clearToken() async {
    _sessionToken = null;
    await _prefs?.remove(_cookieKey);
  }

  Map<String, String> _headers({Map<String, String>? extra}) {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    // Browsers own the Origin and Cookie headers; on web the session cookie
    // is sent automatically because the gateway serves everything same-origin.
    if (kIsWeb) {
      if (extra != null) h.addAll(extra);
      return h;
    }
    h['Origin'] = _audBase;
    if (_sessionToken != null && _sessionToken!.isNotEmpty) {
      h['Cookie'] = '$_cookieName=$_sessionToken';
    }
    if (extra != null) h.addAll(extra);
    return h;
  }

  void _handleSetCookie(http.Response response) {
    final raw = response.headers['set-cookie'];
    if (raw == null) return;
    for (final part in raw.split(',')) {
      final segment = part.trim().split(';').first.trim();
      if (segment.startsWith('$_cookieName=')) {
        final value = segment.substring('$_cookieName='.length);
        if (value.isNotEmpty) {
          _saveToken(value);
          return;
        }
      }
    }
  }

  Future<String?> signUp(String name, String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$_audBase/api/auth/sign-up/email'),
        headers: _headers(),
        body: jsonEncode({'name': name, 'email': email, 'password': password}),
      );
      _handleSetCookie(response);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        try {
          final body = jsonDecode(response.body) as Map<String, dynamic>;
          return (body['message'] ?? body['error'] ?? 'Sign-up failed').toString();
        } catch (_) {
          return 'Sign-up failed (${response.statusCode})';
        }
      }
      return null; // null = success
    } catch (_) {
      return 'Could not reach server. Is the backend running?';
    }
  }

  Future<void> selfProvision() async {
    try {
      await http.post(
        Uri.parse('$_audBase/api/v1/auth/self-provision'),
        headers: _headers(),
        body: jsonEncode({}),
      );
    } catch (_) {}
  }

  String? lastSignInError;

  Future<AudSession?> signIn(String email, String password) async {
    lastSignInError = null;
    try {
      final response = await http.post(
        Uri.parse('$_audBase/api/auth/sign-in/email'),
        headers: _headers(),
        body: jsonEncode({'email': email, 'password': password}),
      );
      _handleSetCookie(response);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        lastSignInError = '[${response.statusCode}] ${response.body}';
        // ignore: avoid_print
        print('SIGN-IN ERROR ${response.statusCode}: ${response.body}');
        return null;
      }
      await selfProvision();
      final sessionData = await getSession();
      return sessionData;
    } catch (e) {
      lastSignInError = e.toString();
      return null;
    }
  }

  Future<void> signOut() async {
    try {
      await http.post(
        Uri.parse('$_audBase/api/auth/sign-out'),
        headers: _headers(),
        body: '{}',
      );
    } catch (_) {}
    await _clearToken();
  }

  Future<AudSession?> getSession() async {
    final data = await get('/api/v1/auth/session');
    if (data == null) return null;
    final authenticated = data['authenticated'] as bool? ?? false;
    if (!authenticated) return null;
    try {
      return AudSession.fromJson(data['session'] as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> get(String path) async {
    try {
      final response = await http.get(
        Uri.parse('$_audBase$path'),
        headers: _headers(),
      );
      _handleSetCookie(response);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> post(String path, Map<String, dynamic> body) async {
    try {
      final response = await http.post(
        Uri.parse('$_audBase$path'),
        headers: _headers(),
        body: jsonEncode(body),
      );
      _handleSetCookie(response);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      if (response.body.isEmpty) return {};
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> postWithHeaders(String path, Map<String, dynamic> body, Map<String, String> extraHeaders) async {
    try {
      final response = await http.post(
        Uri.parse('$_audBase$path'),
        headers: _headers(extra: extraHeaders),
        body: jsonEncode(body),
      );
      _handleSetCookie(response);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      if (response.body.isEmpty) return {};
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> put(String path, Map<String, dynamic> body) async {
    try {
      final response = await http.put(
        Uri.parse('$_audBase$path'),
        headers: _headers(),
        body: jsonEncode(body),
      );
      _handleSetCookie(response);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      if (response.body.isEmpty) return {};
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> patch(String path, Map<String, dynamic> body) async {
    try {
      final response = await http.patch(
        Uri.parse('$_audBase$path'),
        headers: _headers(),
        body: jsonEncode(body),
      );
      _handleSetCookie(response);
      if (response.statusCode < 200 || response.statusCode >= 300) return null;
      if (response.body.isEmpty) return {};
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }
}

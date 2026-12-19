import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/receipt.dart';

class AppUser {
  final String name;
  final String username;
  final String email;
  final String? photoB64;

  const AppUser({
    required this.name,
    this.username = '',
    required this.email,
    this.photoB64,
  });
}

class AuthService {
  AuthService._();

  static final AuthService instance = AuthService._();

  // iOS Simulator  -> http://127.0.0.1:8000/api
  // iPhone ពិត     -> http://IP-របស់-Mac:8000/api  (ipconfig getifaddr en0)
  // Android Emu    -> http://10.0.2.2:8000/api

  
  // flutter run --dart-define=RECEIPT_API_BASE_URL=http://IP:8000/api
  static const String _baseUrl = String.fromEnvironment(
    'RECEIPT_API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000/api',
  );

  static const String _tokenKey = 'auth_token';
  static const String _userKey = 'auth_user';
  static const String _sessionKey = 'auth_session_email';

  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  String? _currentName;
  String? _currentUsername;
  String? _currentEmail;
  String? _photoB64;

  String? get currentName => _currentName;
  String? get currentUsername => _currentUsername;

  String get _base => _baseUrl.replaceFirst(RegExp(r'/$'), '');

  Uri _uri(String path) => Uri.parse('$_base/$path');

  void _notify() {
    changes.value++;
  }

  String _normalizeEmail(String email) {
    return email.trim().toLowerCase();
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
  }

  bool _isValidUsername(String username) {
    return RegExp(r'^[a-zA-Z0-9_.-]{3,30}$').hasMatch(username);
  }

  Map<String, dynamic> _decode(String text) {
    try {
      final decoded = jsonDecode(text);

      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }

      throw Exception('Invalid API response.');
    } on FormatException {
      throw Exception('Server returned invalid JSON.');
    }
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  Future<Map<String, String>> _headers({
    bool json = true,
  }) async {
    final headers = <String, String>{
      'Accept': 'application/json',
    };

    if (json) {
      headers['Content-Type'] = 'application/json; charset=utf-8';
    }

    final token = await getToken();

    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }

    return headers;
  }

  Future<Map<String, dynamic>> _request(
    String path, {
    Map<String, dynamic>? data,
    String method = 'POST',
    bool authenticated = false,
  }) async {
    final headers = await _headers();

    if (!authenticated) {
      headers.remove('Authorization');
    }

    late http.Response response;

    try {
      if (method == 'GET') {
        response = await http
            .get(_uri(path), headers: headers)
            .timeout(const Duration(seconds: 30));
      } else {
        response = await http
            .post(
              _uri(path),
              headers: headers,
              body: jsonEncode(data ?? {}),
            )
            .timeout(const Duration(seconds: 30));
      }
    } on TimeoutException {
      throw Exception(
        'Cannot reach server at $_base. '
        'Check that the backend is running and the base URL is correct.',
      );
    }

    final body = _decode(response.body);

    if (response.statusCode < 200 ||
        response.statusCode >= 300 ||
        body['success'] != true) {
      throw Exception(
        body['message']?.toString() ??
            'Request failed (${response.statusCode}).',
      );
    }

    return body;
  }

  Future<void> _saveSession(
    Map<String, dynamic> body,
  ) async {
    final prefs = await SharedPreferences.getInstance();

    final token = body['token']?.toString();

    if (token == null || token.isEmpty) {
      throw Exception('Login succeeded but API did not return a token.');
    }

    final userData = body['user'];

    if (userData is! Map) {
      throw Exception('API did not return user information.');
    }

    final user = Map<String, dynamic>.from(userData);

    final email = user['email']?.toString() ?? '';
    final name = user['name']?.toString() ?? 'User';

    await prefs.setString(_tokenKey, token);
    await prefs.setString(_userKey, jsonEncode(user));
    await prefs.setString(_sessionKey, email);

    _currentName = name;
    _currentUsername = user['username']?.toString();
    _currentEmail = email;
    _photoB64 = user['photo']?.toString();

    _notify();
  }

  Future<void> _clearSession() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_tokenKey);
    await prefs.remove(_userKey);
    await prefs.remove(_sessionKey);

    _currentName = null;
    _currentUsername = null;
    _currentEmail = null;
    _photoB64 = null;

    _notify();
  }

  Future<bool> restoreSession() async {
    final token = await getToken();

    if (token == null || token.isEmpty) {
      await _clearSession();
      return false;
    }

    try {
      final body = await _request(
        'me.php',
        method: 'GET',
        authenticated: true,
      );

      final userData = body['user'];

      if (userData is! Map) {
        await _clearSession();
        return false;
      }

      final user = Map<String, dynamic>.from(userData);
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString(_userKey, jsonEncode(user));
      await prefs.setString(
        _sessionKey,
        user['email']?.toString() ?? '',
      );

      _currentName = user['name']?.toString() ?? 'User';
      _currentUsername = user['username']?.toString();
      _currentEmail = user['email']?.toString();
      _photoB64 = user['photo']?.toString();

      return true;
    } catch (_) {
      await _clearSession();
      return false;
    }
  }

  Future<bool> isLoggedIn() async {
    return restoreSession();
  }

  Future<AppUser?> currentUser() async {
    final token = await getToken();

    if (token == null || token.isEmpty) {
      return null;
    }

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_userKey);

    if (raw != null) {
      try {
        final user = jsonDecode(raw);

        if (user is Map) {
          final data = Map<String, dynamic>.from(user);

          _currentName = data['name']?.toString();
          _currentUsername = data['username']?.toString();
          _currentEmail = data['email']?.toString();
          _photoB64 = data['photo']?.toString();

          return AppUser(
            name: _currentName ?? 'User',
            username: _currentUsername ?? '',
            email: _currentEmail ?? '',
            photoB64: _photoB64,
          );
        }
      } catch (_) {}
    }

    if (await restoreSession()) {
      return currentUser();
    }

    return null;
  }

  Future<String?> register({
    String? name,
    String? username,
    required String email,
    required String password,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final trimmedName = name?.trim() ?? '';
    final trimmedUsername = username?.trim() ?? '';

    if (!_isValidEmail(normalizedEmail)) {
      return 'Invalid email';
    }

    if (password.length < 6) {
      return 'Password must be at least 6 characters';
    }

    if (trimmedUsername.isNotEmpty && !_isValidUsername(trimmedUsername)) {
      return 'Invalid username';
    }

    try {
      final body = await _request(
        'signup.php',
        data: {
          'name': trimmedName.isEmpty ? 'User' : trimmedName,
          if (trimmedUsername.isNotEmpty) 'username': trimmedUsername,
          'email': normalizedEmail,
          'password': password,
        },
      );

      await _saveSession(body);
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> signUp(
    String name,
    String email,
    String password,
  ) {
    return register(
      name: name,
      email: email,
      password: password,
    );
  }

  Future<String?> login(
    String email,
    String password,
  ) async {
    final normalizedEmail = _normalizeEmail(email);

    if (!_isValidEmail(normalizedEmail)) {
      return 'Wrong email or password';
    }

    try {
      final body = await _request(
        'login.php',
        data: {
          'email': normalizedEmail,
          'password': password,
        },
      );

      await _saveSession(body);
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<String?> updateProfile({
    required String name,
    String? username,
    required String email,
  }) async {
    final newName = name.trim();
    final newUsername = username?.trim() ?? '';
    final normalizedEmail = _normalizeEmail(email);

    if (newName.isEmpty) {
      return 'Name is required';
    }

    if (newUsername.isNotEmpty && !_isValidUsername(newUsername)) {
      return 'Invalid username';
    }

    if (!_isValidEmail(normalizedEmail)) {
      return 'Invalid email';
    }

    try {
      final body = await _request(
        'update_profile.php',
        data: {
          'name': newName,
          if (newUsername.isNotEmpty) 'username': newUsername,
          'email': normalizedEmail,
        },
        authenticated: true,
      );

      if (body['user'] is Map) {
        final user = Map<String, dynamic>.from(body['user']);
        final prefs = await SharedPreferences.getInstance();

        await prefs.setString(_userKey, jsonEncode(user));
        await prefs.setString(
          _sessionKey,
          user['email']?.toString() ?? normalizedEmail,
        );

        _currentName = user['name']?.toString() ?? newName;
        _currentUsername = user['username']?.toString();
        _currentEmail = user['email']?.toString() ?? normalizedEmail;
      }

      _notify();
      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<void> setPhoto(String? photoB64) async {
    try {
      final body = await _request(
        'update_profile.php',
        data: {
          'photo': photoB64,
        },
        authenticated: true,
      );

      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_userKey);

      Map<String, dynamic> user = {};

      if (raw != null) {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          user = Map<String, dynamic>.from(decoded);
        }
      }

      user['photo'] = photoB64;

      if (body['user'] is Map) {
        user = Map<String, dynamic>.from(body['user']);
      }

      await prefs.setString(_userKey, jsonEncode(user));
      _photoB64 = photoB64;

      _notify();
    } catch (e) {
      throw Exception(
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  Future<String?> changePassword(
    String oldPassword,
    String newPassword,
  ) async {
    if (newPassword.length < 6) {
      return 'Password must be at least 6 characters';
    }

    try {
      await _request(
        'change_password.php',
        data: {
          'old_password': oldPassword,
          'new_password': newPassword,
        },
        authenticated: true,
      );

      return null;
    } catch (e) {
      return e.toString().replaceFirst('Exception: ', '');
    }
  }

  Future<void> logout() async {
    try {
      await _request(
        'logout.php',
        authenticated: true,
      );
    } catch (_) {
      // Clear local session even if server is unavailable.
    }

    await _clearSession();
  }

  Future<void> updateNotes(int id, String notes) async {
    // ReceiptApiService handles receipt notes.
  }

  Future<void> insert(Receipt receipt) async {
    // ReceiptApiService handles receipt saving.
  }

  Future<Object?> getAnalytics() async {
    return null;
  }
}
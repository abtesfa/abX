
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/config/app_config.dart';
import '../../../core/database/local_database.dart';

class ProfileService {
  static const _tokenKey = 'abx_access_token';
  static const _refreshTokenKey = 'abx_refresh_token';
  static const _nameKey = 'abx_user_name';
  static const _emailKey = 'abx_user_email';

  static const FlutterSecureStorage _secureStorage =
      FlutterSecureStorage();

  static final ValueNotifier<int> sessionVersion = ValueNotifier<int>(0);

  static Future<String?>? _refreshInProgress;

  // --------------------------------------------------
  // SESSION RESTORATION
  // --------------------------------------------------

  static Future<bool> restoreSession() async {
    await _migrateLegacyAccessToken();

    final accessToken =
        await _secureStorage.read(key: _tokenKey);
    final refreshToken =
        await _secureStorage.read(key: _refreshTokenKey);

    if (accessToken == null && refreshToken == null) {
      return false;
    }

    // If a refresh token exists, rotate it and obtain a fresh
    // access token before opening the authenticated area.
    if (refreshToken != null && refreshToken.isNotEmpty) {
      try {
        final newToken = await _refreshAccessToken();
        return newToken != null;
      } catch (_) {
        // A temporary network problem should not immediately
        // log out a user whose existing access token is valid.
        return accessToken != null &&
            !_isAccessTokenExpired(accessToken);
      }
    }

    // Older sessions may have an access token but no refresh
    // token. Keep using it while it remains valid.
    return accessToken != null &&
        !_isAccessTokenExpired(accessToken);
  }

  // Preserve access tokens saved by older app versions.
  static Future<void> _migrateLegacyAccessToken() async {
    final secureToken =
        await _secureStorage.read(key: _tokenKey);

    if (secureToken != null && secureToken.isNotEmpty) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final oldToken = prefs.getString(_tokenKey);

    if (oldToken != null && oldToken.isNotEmpty) {
      await _secureStorage.write(
        key: _tokenKey,
        value: oldToken,
      );
      await prefs.remove(_tokenKey);
    }
  }

  // --------------------------------------------------
  // TOKEN ACCESS AND REFRESH
  // --------------------------------------------------

  static Future<String?> token() async {
    await _migrateLegacyAccessToken();

    var accessToken =
        await _secureStorage.read(key: _tokenKey);
    final refreshToken =
        await _secureStorage.read(key: _refreshTokenKey);

    if (accessToken == null || _isAccessTokenExpiring(accessToken)) {
      if (refreshToken != null && refreshToken.isNotEmpty) {
        try {
          accessToken = await _refreshAccessToken();
        } catch (_) {
          // Keep the existing token if it is still valid.
          if (accessToken == null ||
              _isAccessTokenExpired(accessToken)) {
            return null;
          }
        }
      }
    }

    if (accessToken == null ||
        _isAccessTokenExpired(accessToken)) {
      return null;
    }

    return accessToken;
  }

  static Future<String?> _refreshAccessToken() {
    if (_refreshInProgress != null) {
      return _refreshInProgress!;
    }

    final future = _performRefresh();
    _refreshInProgress = future;

    return future.whenComplete(() {
      _refreshInProgress = null;
    });
  }

  static Future<String?> _performRefresh() async {
    final refreshToken =
        await _secureStorage.read(key: _refreshTokenKey);

    if (refreshToken == null || refreshToken.isEmpty) {
      return null;
    }

    final response = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}/auth/refresh'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'refreshToken': refreshToken}),
    );

    final body = _decode(response);

    if (response.statusCode != 200) {
      throw Exception(
        body['message'] ?? 'Could not refresh your session',
      );
    }

    final newAccessToken = body['accessToken']?.toString();
    final newRefreshToken = body['refreshToken']?.toString();

    if (newAccessToken == null ||
        newAccessToken.isEmpty ||
        newRefreshToken == null ||
        newRefreshToken.isEmpty) {
      throw Exception('Invalid session response from server');
    }

    await _secureStorage.write(
      key: _tokenKey,
      value: newAccessToken,
    );

    await _secureStorage.write(
      key: _refreshTokenKey,
      value: newRefreshToken,
    );

    sessionVersion.value++;

    return newAccessToken;
  }

  static bool _isAccessTokenExpiring(String token) {
    final expiry = _accessTokenExpiry(token);

    if (expiry == null) return true;

    return expiry.isBefore(
      DateTime.now().add(const Duration(minutes: 1)),
    );
  }

  static bool _isAccessTokenExpired(String token) {
    final expiry = _accessTokenExpiry(token);

    if (expiry == null) return true;

    return !expiry.isAfter(DateTime.now());
  }

  static DateTime? _accessTokenExpiry(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;

      final normalized = base64Url.normalize(parts[1]);
      final payload = jsonDecode(
        utf8.decode(base64Url.decode(normalized)),
      );

      if (payload is! Map<String, dynamic>) return null;

      final exp = payload['exp'];
      if (exp is! num) return null;

      return DateTime.fromMillisecondsSinceEpoch(
        exp.toInt() * 1000,
      );
    } catch (_) {
      return null;
    }
  }

  // --------------------------------------------------
  // SAVE AND LOG OUT
  // --------------------------------------------------

  static Future<void> saveSession(
      Map<String, dynamic> data) async {
    final accessToken = data['accessToken']?.toString();
    final refreshToken = data['refreshToken']?.toString();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Server did not provide an access token');
    }

    if (refreshToken == null || refreshToken.isEmpty) {
      throw Exception('Server did not provide a refresh token');
    }

    await _secureStorage.write(
      key: _tokenKey,
      value: accessToken,
    );

    await _secureStorage.write(
      key: _refreshTokenKey,
      value: refreshToken,
    );

    final prefs = await SharedPreferences.getInstance();

    if (data['fullName'] != null) {
      await prefs.setString(
        _nameKey,
        data['fullName'].toString(),
      );
    }

    if (data['email'] != null) {
      await prefs.setString(
        _emailKey,
        data['email'].toString(),
      );
    }

    sessionVersion.value++;
  }

  static Future<void> logout() async {
    final refreshToken =
        await _secureStorage.read(key: _refreshTokenKey);

    // Revoke the server session when possible.
    if (refreshToken != null && refreshToken.isNotEmpty) {
      try {
        await http.post(
          Uri.parse('${AppConfig.apiBaseUrl}/auth/logout'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'refreshToken': refreshToken}),
        );
      } catch (_) {
        // Local logout must still work if the server is offline.
      }
    }

    await _secureStorage.delete(key: _tokenKey);
    await _secureStorage.delete(key: _refreshTokenKey);

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_nameKey);
    await prefs.remove(_emailKey);

    sessionVersion.value++;
  }

  // --------------------------------------------------
  // SIGNUP AND LOGIN
  // --------------------------------------------------

  static Future<Map<String, dynamic>> signup(
      String fullName, String email, String password) async {
    final response = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}/auth/signup'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'fullName': fullName.trim(),
        'email': email.trim(),
        'password': password,
      }),
    );

    final body = _decode(response);

    if (response.statusCode != 201) {
      throw Exception(
        body['message'] ?? 'Unable to create account',
      );
    }

    await saveSession(body);
    return body;
  }

  static Future<Map<String, dynamic>> login(
      String email, String password) async {
    final response = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}/auth/login'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email.trim(),
        'password': password,
      }),
    );

    final body = _decode(response);

    if (response.statusCode != 200) {
      throw Exception(body['message'] ?? 'Unable to sign in');
    }

    await saveSession(body);
    return body;
  }

  // --------------------------------------------------
  // PASSWORD RESET
  // --------------------------------------------------

  static Future<void> requestPasswordReset(String email) async {
    final response = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}/auth/forgot-password'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'email': email.trim()}),
    );

    final body = _decode(response);

    if (response.statusCode != 202) {
      throw Exception(
        body['message'] ?? 'Could not request a reset code',
      );
    }
  }

  static Future<void> resetPassword({
    required String email,
    required String code,
    required String newPassword,
  }) async {
    final response = await http.post(
      Uri.parse('${AppConfig.apiBaseUrl}/auth/reset-password'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email.trim(),
        'code': code.trim(),
        'newPassword': newPassword,
      }),
    );

    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      final body = _decode(response);
      throw Exception(
        body['message'] ?? 'Password reset failed',
      );
    }
  }

  // --------------------------------------------------
  // PROFILE
  // --------------------------------------------------

  static Future<Map<String, dynamic>> me() async {
    final response = await http.get(
      Uri.parse('${AppConfig.apiBaseUrl}/users/me'),
      headers: await _headers(),
    );

    final body = _decode(response);

    if (response.statusCode != 200) {
      throw Exception(
        body['message'] ?? 'Could not load profile',
      );
    }

    return body;
  }

  static Future<void> uploadAvatar(XFile file) async {
    final accessToken = await token();

    if (accessToken == null || accessToken.isEmpty) {
      throw Exception(
        'Sign in before uploading a profile photo.',
      );
    }

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${AppConfig.apiBaseUrl}/users/me/avatar'),
    );

    request.headers['Authorization'] = 'Bearer $accessToken';
    request.files.add(
      await http.MultipartFile.fromPath('file', file.path),
    );

    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);

    if (response.statusCode == 401) {
      throw Exception(
        'Your session has expired. Please try again.',
      );
    }

    if (response.statusCode == 403) {
      final body = _decode(response);
      throw Exception(
        body['message'] ??
            'The server denied permission to update your profile photo.',
      );
    }

    if (response.statusCode != 200) {
      final body = _decode(response);
      throw Exception(
        body['message'] ??
            'Image upload failed (HTTP ${response.statusCode}).',
      );
    }
  }

  static Future<Map<String, dynamic>> updateProfile({
    required String fullName,
    required String email,
  }) async {
    final response = await http.put(
      Uri.parse('${AppConfig.apiBaseUrl}/users/me'),
      headers: {
        ...await _headers(),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'fullName': fullName.trim(),
        'email': email.trim(),
      }),
    );

    final body = _decode(response);

    if (response.statusCode != 200) {
      throw Exception(
        body['message'] ?? 'Could not update profile',
      );
    }

    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _nameKey,
      body['fullName'].toString(),
    );

    await prefs.setString(
      _emailKey,
      body['email'].toString(),
    );

    return body;
  }

  static Future<void> deleteAccount(String password) async {
    final response = await http.delete(
      Uri.parse('${AppConfig.apiBaseUrl}/users/me'),
      headers: {
        ...await _headers(),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'password': password}),
    );

    final body = _decode(response);

    if (response.statusCode != 200 &&
        response.statusCode != 204) {
      throw Exception(
        body['message'] ?? 'Could not delete account',
      );
    }

    await LocalDatabase.instance.clearAllUserData();
    await logout();
  }

  static Future<void> changePassword(
      String currentPassword, String newPassword) async {
    final response = await http.put(
      Uri.parse('${AppConfig.apiBaseUrl}/users/me/password'),
      headers: {
        ...await _headers(),
        'Content-Type': 'application/json',
      },
      body: jsonEncode({
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      }),
    );

    final body = _decode(response);

    if (response.statusCode != 200) {
      throw Exception(
        body['message'] ?? 'Password update failed',
      );
    }
  }

  static Future<Uint8List?> avatarBytes() async {
    final response = await http.get(
      Uri.parse('${AppConfig.apiBaseUrl}/users/me/avatar'),
      headers: await _headers(),
    );

    if (response.statusCode == 404) return null;

    if (response.statusCode != 200) {
      throw Exception('Could not load profile image');
    }

    return response.bodyBytes;
  }

  // --------------------------------------------------
  // HTTP HELPERS
  // --------------------------------------------------

  static Future<Map<String, String>> _headers() async {
    final accessToken = await token();

    return {
      'Authorization': 'Bearer ${accessToken ?? ''}',
    };
  }

  static Map<String, dynamic> _decode(
      http.Response response) {
    final responseBody = response.body.trim();

    if (responseBody.isEmpty) return {};

    try {
      final decoded = jsonDecode(responseBody);

      if (decoded is Map<String, dynamic>) {
        final detail = decoded['detail'];

        if (decoded['message'] == null && detail is String) {
          return {...decoded, 'message': detail};
        }

        return decoded;
      }

      if (decoded is String) {
        return {'message': decoded};
      }

      return {
        'message': 'Unexpected response format from server.',
      };
    } on FormatException {
      return {'message': responseBody};
    }
  }
}

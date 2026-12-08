import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/config/app_config.dart';
import '../../../core/database/local_database.dart';

class ProfileService {
  static const _tokenKey = 'abx_access_token';
  static const _nameKey = 'abx_user_name';
  static const _emailKey = 'abx_user_email';
  static final ValueNotifier<int> sessionVersion = ValueNotifier<int>(0);

  static Future<String?> token() async =>
      (await SharedPreferences.getInstance()).getString(_tokenKey);

  static Future<void> saveSession(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, data['accessToken'] as String);
    if (data['fullName'] != null) {
      await prefs.setString(_nameKey, data['fullName'].toString());
    }
    if (data['email'] != null) {
      await prefs.setString(_emailKey, data['email'].toString());
    }
    sessionVersion.value++;
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_nameKey);
    await prefs.remove(_emailKey);
    sessionVersion.value++;
  }

  static Future<Map<String, dynamic>> signup(
      String fullName, String email, String password) async {
    final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/auth/signup'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'fullName': fullName.trim(),
          'email': email.trim(),
          'password': password
        }));
    final body = _decode(response);
    if (response.statusCode != 201) {
      throw Exception(body['message'] ?? 'Unable to create account');
    }
    await saveSession(body);
    return body;
  }

  static Future<Map<String, dynamic>> login(
      String email, String password) async {
    final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email.trim(), 'password': password}));
    final body = _decode(response);
    if (response.statusCode != 200) {
      throw Exception(body['message'] ?? 'Unable to sign in');
    }
    await saveSession(body);
    return body;
  }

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
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final body = _decode(response);
      throw Exception(body['message'] ?? 'Password reset failed');
    }
  }

  static Future<Map<String, dynamic>> me() async {
    final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/users/me'),
        headers: await _headers());
    final body = _decode(response);
    if (response.statusCode != 200) {
      throw Exception(body['message'] ?? 'Could not load profile');
    }
    return body;
  }

  static Future<void> uploadAvatar(XFile file) async {
    final accessToken = await token();
    if (accessToken == null || accessToken.isEmpty) {
      throw Exception('Sign in before uploading a profile photo.');
    }

    final request = http.MultipartRequest(
        'POST', Uri.parse('${AppConfig.apiBaseUrl}/users/me/avatar'));
    request.headers['Authorization'] = 'Bearer $accessToken';
    request.files.add(await http.MultipartFile.fromPath('file', file.path));
    final streamed = await request.send();
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 401) {
      throw Exception(
          'Your session has expired. Sign in again to upload a profile photo.');
    }
    if (response.statusCode == 403) {
      final body = _decode(response);
      throw Exception(body['message'] ??
          'The server denied permission to update your profile photo.');
    }
    if (response.statusCode != 200) {
      final body = _decode(response);
      throw Exception(body['message'] ??
          'Image upload failed (HTTP ${response.statusCode}).');
    }
  }

  static Future<Map<String, dynamic>> updateProfile({
    required String fullName,
    required String email,
  }) async {
    final response = await http.put(
      Uri.parse('${AppConfig.apiBaseUrl}/users/me'),
      headers: {...await _headers(), 'Content-Type': 'application/json'},
      body: jsonEncode({
        'fullName': fullName.trim(),
        'email': email.trim(),
      }),
    );
    final body = _decode(response);
    if (response.statusCode != 200) {
      throw Exception(body['message'] ?? 'Could not update profile');
    }
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_nameKey, body['fullName'].toString());
    await preferences.setString(_emailKey, body['email'].toString());
    return body;
  }

  static Future<void> deleteAccount(String password) async {
    final response = await http.delete(
      Uri.parse('${AppConfig.apiBaseUrl}/users/me'),
      headers: {...await _headers(), 'Content-Type': 'application/json'},
      body: jsonEncode({'password': password}),
    );
    final body = _decode(response);
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(body['message'] ?? 'Could not delete account');
    }
    await LocalDatabase.instance.clearAllUserData();
    await logout();
  }

  static Future<void> changePassword(
      String currentPassword, String newPassword) async {
    final response = await http.put(
        Uri.parse('${AppConfig.apiBaseUrl}/users/me/password'),
        headers: {...await _headers(), 'Content-Type': 'application/json'},
        body: jsonEncode(
            {'currentPassword': currentPassword, 'newPassword': newPassword}));
    final body = _decode(response);
    if (response.statusCode != 200) {
      throw Exception(body['message'] ?? 'Password update failed');
    }
  }

  static Future<Uint8List?> avatarBytes() async {
    final response = await http.get(
        Uri.parse('${AppConfig.apiBaseUrl}/users/me/avatar'),
        headers: await _headers());
    if (response.statusCode == 404) return null;
    if (response.statusCode != 200) {
      throw Exception('Could not load profile image');
    }
    return response.bodyBytes;
  }

  static Future<Map<String, String>> _headers() async =>
      {'Authorization': 'Bearer ${await token() ?? ''}'};
  static Map<String, dynamic> _decode(http.Response response) {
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
      if (decoded is String) return {'message': decoded};
      return {'message': 'Unexpected response format from server.'};
    } on FormatException {
      return {'message': responseBody};
    }
  }
}

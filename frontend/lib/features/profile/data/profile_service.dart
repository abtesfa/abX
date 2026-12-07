import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/config/app_config.dart';

class ProfileService {
  static const _tokenKey = 'abx_access_token';
  static const _nameKey = 'abx_user_name';
  static const _emailKey = 'abx_user_email';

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
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_nameKey);
    await prefs.remove(_emailKey);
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
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw Exception(
          'Your session has expired. Sign in again to upload a profile photo.');
    }
    if (response.statusCode != 200) {
      final body = _decode(response);
      throw Exception(body['message'] ??
          'Image upload failed (HTTP ${response.statusCode}).');
    }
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
    try {
      return jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      return {
        'message':
            response.body.isEmpty ? 'Unexpected server response' : response.body
      };
    }
  }
}

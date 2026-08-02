import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'token_storage.dart';

class UserCache {
  static const String _key = 'current_user';

  static Future<void> saveUser(Map<String, dynamic> userJson) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(userJson));

    // Save JWT tokens securely if present in login/refresh response
    final String? accessToken = userJson['access_token']?.toString();
    final String? refreshToken = userJson['refresh_token']?.toString();

    if (accessToken != null && refreshToken != null) {
      await TokenStorage.saveTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
    }
  }

  static Future<Map<String, dynamic>> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);

    if (raw == null || raw.isEmpty) {
      return <String, dynamic>{};
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}

    return <String, dynamic>{};
  }

  static Future<void> clearUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    await TokenStorage.clearTokens();
  }
}

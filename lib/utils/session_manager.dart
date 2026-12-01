import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';

class SessionManager {
  static const String _keyUserJson = 'finflow_user_json';
  static const String _keyLoginTimeMs = 'finflow_login_time_ms';
  static const Duration sessionTimeout = Duration(days: 30);

  static Future<void> saveLoginSession(User user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserJson, jsonEncode(user.toJson()));
    await prefs.setInt(_keyLoginTimeMs, DateTime.now().millisecondsSinceEpoch);
  }

  static Future<void> updateNamaLengkap(String namaBaru) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyUserJson);
    if (raw == null) return;

    final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    map['nama_lengkap'] = namaBaru;
    await prefs.setString(_keyUserJson, jsonEncode(map));
  }

  static Future<User?> getActiveUserIfValid() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyUserJson);
    final loginTimeMs = prefs.getInt(_keyLoginTimeMs);

    if (raw == null || loginTimeMs == null) return null;

    final elapsedMs = DateTime.now().millisecondsSinceEpoch - loginTimeMs;
    if (elapsedMs > sessionTimeout.inMilliseconds) {
      await clearSession();
      return null;
    }

    final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    return User.fromJson(map);
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUserJson);
    await prefs.remove(_keyLoginTimeMs);
  }
}
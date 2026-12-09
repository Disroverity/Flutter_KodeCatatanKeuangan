import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user.dart';
import 'api_client.dart';

/// Menyimpan sesi login (data user + token JWT) di penyimpanan lokal perangkat.
class SessionManager {
  static const String _keyUserJson = 'finflow_user_json';
  static const String _keyLoginTimeMs = 'finflow_login_time_ms';
  static const String _keyToken = 'finflow_token';

  /// Selaraskan dengan JWT_EXPIRES_IN di backend (.env). Bila server menolak token lebih awal,
  /// ApiClient.onUnauthorized tetap melakukan logout otomatis.
  static const Duration sessionTimeout = Duration(days: 7);

  static Future<void> saveLoginSession(User user, String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserJson, jsonEncode(user.toJson()));
    await prefs.setString(_keyToken, token);
    await prefs.setInt(_keyLoginTimeMs, DateTime.now().millisecondsSinceEpoch);
    ApiClient.token = token;
  }

  static Future<void> updateNamaLengkap(String namaBaru) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyUserJson);
    if (raw == null) return;

    final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    map['nama_lengkap'] = namaBaru;
    await prefs.setString(_keyUserJson, jsonEncode(map));
  }

  /// Mengembalikan user bila sesi masih berlaku, sekaligus memulihkan token ke ApiClient.
  /// Sesi lama tanpa token (dari versi sebelum JWT) dianggap tidak valid -> login ulang.
  static Future<User?> getActiveUserIfValid() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyUserJson);
    final token = prefs.getString(_keyToken);
    final loginTimeMs = prefs.getInt(_keyLoginTimeMs);

    if (raw == null || token == null || loginTimeMs == null) {
      if (raw != null || token != null) await clearSession();
      return null;
    }

    final elapsedMs = DateTime.now().millisecondsSinceEpoch - loginTimeMs;
    if (elapsedMs > sessionTimeout.inMilliseconds) {
      await clearSession();
      return null;
    }

    try {
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final user = User.fromJson(map);
      ApiClient.token = token;
      return user;
    } catch (_) {
      await clearSession(); // data sesi rusak
      return null;
    }
  }

  static Future<void> clearSession() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUserJson);
    await prefs.remove(_keyLoginTimeMs);
    await prefs.remove(_keyToken);
    ApiClient.token = null;
  }
}

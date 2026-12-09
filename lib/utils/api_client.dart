import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

/// Satu-satunya pintu komunikasi ke backend.
///
/// - Menyisipkan header `Authorization: Bearer <token>` otomatis.
/// - Timeout, respons non-JSON, dan gangguan jaringan selalu diubah menjadi
///   `{'success': false, 'message': ...}` sehingga pemanggil tidak perlu try/catch.
/// - Respons 401 (token habis/tidak valid) memanggil [onUnauthorized] sekali untuk logout.
class ApiClient {
  static const Duration timeout = Duration(seconds: 15);

  /// Token JWT sesi aktif (diisi oleh SessionManager saat login / pemulihan sesi).
  static String? token;

  /// Dipanggil saat server menolak token. Diatur di main.dart (logout + ke halaman login).
  static Future<void> Function()? onUnauthorized;

  static http.Client _client = http.Client();
  static bool _menanganiSesiHabis = false;

  /// Mengganti http.Client (untuk pengujian dengan MockClient).
  @visibleForTesting
  static set client(http.Client c) => _client = c;

  static Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) =>
      request('GET', path, query: query);

  static Future<Map<String, dynamic>> post(String path, {Object? body, bool auth = true}) =>
      request('POST', path, body: body, auth: auth);

  static Future<Map<String, dynamic>> put(String path, {Object? body}) =>
      request('PUT', path, body: body);

  static Future<Map<String, dynamic>> delete(String path, {Map<String, String>? query}) =>
      request('DELETE', path, query: query);

  static Future<Map<String, dynamic>> request(
    String method,
    String path, {
    Object? body,
    Map<String, String>? query,
    bool auth = true,
  }) async {
    try {
      var uri = Uri.parse('${ApiConfig.baseUrl}$path');
      if (query != null && query.isNotEmpty) {
        uri = uri.replace(queryParameters: query);
      }

      final headers = <String, String>{'Content-Type': 'application/json'};
      if (auth && token != null) headers['Authorization'] = 'Bearer $token';
      final encoded = body == null ? null : jsonEncode(body);

      final Future<http.Response> future = switch (method) {
        'GET' => _client.get(uri, headers: headers),
        'POST' => _client.post(uri, headers: headers, body: encoded),
        'PUT' => _client.put(uri, headers: headers, body: encoded),
        'DELETE' => _client.delete(uri, headers: headers),
        _ => throw ArgumentError('Method HTTP tidak didukung: $method'),
      };
      final response = await future.timeout(timeout);

      final decoded = _decode(response.body);
      if (response.statusCode == 401 && auth) await _tanganiSesiHabis();
      if (decoded == null) {
        return {
          'success': false,
          'message': 'Respons server tidak valid (kode ${response.statusCode}).',
        };
      }
      return decoded;
    } on TimeoutException {
      return {'success': false, 'message': 'Server tidak merespons. Periksa koneksi lalu coba lagi.'};
    } on FormatException {
      return {'success': false, 'message': 'Respons server tidak valid.'};
    } catch (_) {
      return {'success': false, 'message': 'Tidak dapat terhubung ke server.'};
    }
  }

  static Map<String, dynamic>? _decode(String body) {
    try {
      final data = jsonDecode(body);
      return data is Map<String, dynamic> ? data : null;
    } on FormatException {
      return null;
    }
  }

  static Future<void> _tanganiSesiHabis() async {
    if (_menanganiSesiHabis) return; // beberapa request gagal bersamaan -> logout sekali saja
    _menanganiSesiHabis = true;
    try {
      await onUnauthorized?.call();
    } finally {
      _menanganiSesiHabis = false;
    }
  }
}

import '../models/user.dart';
import '../utils/api_client.dart';

class AuthController {
  /// Login. Bila berhasil, hasil berisi 'user' (User) dan 'token' (JWT) untuk disimpan sebagai sesi.
  Future<Map<String, dynamic>> login(String username, String password) async {
    final data = await ApiClient.post(
      '/login',
      body: {'username': username, 'password': password},
      auth: false,
    );

    if (data['success'] == true && data['user'] is Map && data['token'] is String) {
      return {
        'success': true,
        'message': data['message'],
        'user': User.fromJson(Map<String, dynamic>.from(data['user'] as Map)),
        'token': data['token'],
      };
    }
    return {'success': false, 'message': data['message'] ?? 'Login gagal'};
  }

  Future<Map<String, dynamic>> register(
      String nama, String username, String password, String confirmPassword) async {
    if (password != confirmPassword) {
      return {'success': false, 'message': 'Konfirmasi password tidak sesuai!'};
    }
    final data = await ApiClient.post(
      '/register',
      body: {'nama_lengkap': nama, 'username': username, 'password': password},
      auth: false,
    );
    return {
      'success': data['success'] ?? false,
      'message': data['message'] ?? 'Registrasi gagal',
    };
  }
}

import '../utils/api_client.dart';

typedef ProfilResult = Map<String, dynamic>;

/// Catatan: identitas pengguna diambil server dari token login, jadi parameter [userId]
/// di bawah ini tidak lagi dikirim ke server (dipertahankan agar pemanggil tidak berubah).
class ProfilController {
  // Ambil profil user + generate default email username@mail.com
  Future<ProfilResult> getProfil(String userId) => ApiClient.get('/profil');

  // Validasi Edit Profil
  String? validateProfileData({
    required String namaLengkap,
    required String email,
    required String noTelp,
  }) {
    if (namaLengkap.trim().isEmpty || email.trim().isEmpty) {
      return 'Data profil tidak boleh kosong';
    }
    final emailRegex = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
    if (!emailRegex.hasMatch(email.trim())) {
      return 'Format email tidak valid';
    }
    if (noTelp.trim().isNotEmpty && !RegExp(r'^[0-9+\-\s]{6,20}$').hasMatch(noTelp.trim())) {
      return 'Format nomor telepon tidak valid';
    }
    return null;
  }

  // Update Profil
  Future<ProfilResult> updateProfile({
    required String userId,
    required String namaLengkap,
    required String email,
    required String noTelp,
    required String fotoProfil,
  }) {
    return ApiClient.put('/profil', body: {
      'nama_lengkap': namaLengkap.trim(),
      'email': email.trim(),
      'no_telp': noTelp.trim(),
      'foto_profil': fotoProfil,
    });
  }

  // Validasi Ubah Password
  String? validatePasswordInput({
    required String passLama,
    required String passBaru,
    required String confirmPassBaru,
  }) {
    if (passLama.isEmpty || passBaru.isEmpty || confirmPassBaru.isEmpty) {
      return 'Data password tidak boleh kosong';
    }
    if (passBaru != confirmPassBaru || passBaru.length < 4) {
      return 'Password baru minimal 4 karakter dan harus sama dengan konfirmasi';
    }
    return null;
  }

  // Ubah Password
  Future<ProfilResult> changePassword({
    required String userId,
    required String passLama,
    required String passBaru,
    required String confirmPassBaru,
  }) {
    return ApiClient.put('/profil/password', body: {
      'password_lama': passLama,
      'password_baru': passBaru,
      'konfirmasi_password': confirmPassBaru,
    });
  }

  // Simpan Toggle Notifikasi
  Future<ProfilResult> updateNotifikasi(String userId, bool aktif) {
    return ApiClient.put('/profil/notifikasi', body: {'notif_aktif': aktif});
  }

  // Helper statis untuk mencatat log kejadian dari halaman manapun (gagal mencatat diabaikan).
  static Future<void> catatAktivitas({
    required String userId,
    required String modul,
    required String aksi,
    String detail = '',
  }) async {
    await ApiClient.post('/logs', body: {'modul': modul, 'aksi': aksi, 'detail': detail});
  }

  // Ambil daftar log aktivitas milik user yang login
  Future<List<Map<String, dynamic>>> getActivityLogs(String userId) async {
    final body = await ApiClient.get('/logs');
    if (body['success'] == true) {
      return List<Map<String, dynamic>>.from(body['logs'] ?? []);
    }
    return [];
  }
}

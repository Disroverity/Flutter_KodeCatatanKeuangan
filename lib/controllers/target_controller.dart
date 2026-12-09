import '../models/target_keuangan.dart';
import '../utils/api_client.dart';
import '../utils/formatters.dart';

typedef ApiResult = Map<String, dynamic>;

/// Catatan: identitas pengguna diambil server dari token login, jadi parameter [userId]
/// di bawah ini tidak lagi dikirim ke server (dipertahankan agar pemanggil tidak berubah).
class TargetController {
  // Ambil Daftar Target
  Future<ApiResult> ambilDaftarTarget(String userId) async {
    final body = await ApiClient.get('/target');
    if (body['success'] != true) {
      return {
        'success': false,
        'targets': <TargetKeuangan>[],
        if (body['message'] != null) 'message': body['message'],
      };
    }

    try {
      final List rawTargets = body['targets'] ?? [];
      final targets = rawTargets.map((e) => TargetKeuangan.fromJson(e)).toList();

      final limitRaw = body['limit_harian'] ?? {};
      return {
        'success': true,
        'targets': targets,
        'is_aktif': limitRaw['is_aktif'] == 1 || limitRaw['is_aktif'] == true,
        'jumlah_limit': double.tryParse(limitRaw['jumlah_limit'].toString()) ?? 100000.0,
        'ambang_persen': int.tryParse(limitRaw['ambang_persen'].toString()) ?? 80,
        'notif_push': limitRaw['notif_push'] == 1 || limitRaw['notif_push'] == true,
        'pengeluaran_hari_ini': double.tryParse(body['pengeluaran_hari_ini'].toString()) ?? 0.0,
      };
    } catch (_) {
      return {
        'success': false,
        'targets': <TargetKeuangan>[],
        'message': 'Data target dari server tidak dapat dibaca.',
      };
    }
  }

  // Defensive Programming
  String? validasiDataTarget({
    required String namaTarget,
    required String nominalText,
    required DateTime? tenggat,
    String? terkumpulText,
  }) {
    if (namaTarget.trim().isEmpty) {
      return 'Data belum lengkap, mohon isi nama target';
    }
    final nominal = parseNominal(nominalText);
    if (nominal == null || nominal <= 0) {
      return 'Data belum lengkap, mohon isi jumlah target dengan valid';
    }
    if (tenggat == null) {
      return 'Data belum lengkap, mohon isi tenggat';
    }
    if (terkumpulText != null && terkumpulText.trim().isNotEmpty) {
      final terkumpul = parseNominal(terkumpulText);
      if (terkumpul == null || terkumpul < 0) {
        return 'Nominal terkumpul tidak boleh bernilai negatif';
      }
    }
    return null;
  }

  // Simpan Target
  Future<ApiResult> simpanTarget({
    required String userId,
    required String jenis,
    required String namaTarget,
    required double nominalTarget,
    double nominalTerkumpul = 0,
    required DateTime tenggat,
    String keterangan = '',
    bool batasiHarian = false,
  }) {
    return ApiClient.post('/target', body: {
      'jenis': jenis,
      'nama_target': namaTarget,
      'nominal_target': nominalTarget,
      'nominal_terkumpul': nominalTerkumpul,
      'tenggat': formatTanggalApi(tenggat),
      'keterangan': keterangan,
      'batasi_harian': batasiHarian,
    });
  }

  // Edit Target
  Future<ApiResult> updateTarget({
    required int targetId,
    required String jenis,
    required String namaTarget,
    required double nominalTarget,
    required double nominalTerkumpul,
    required DateTime tenggat,
    String keterangan = '',
  }) {
    return ApiClient.put('/target/$targetId', body: {
      'jenis': jenis,
      'nama_target': namaTarget,
      'nominal_target': nominalTarget,
      'nominal_terkumpul': nominalTerkumpul,
      'tenggat': formatTanggalApi(tenggat),
      'keterangan': keterangan,
    });
  }

  // Hapus Target
  Future<ApiResult> deleteTarget(int targetId) => ApiClient.delete('/target/$targetId');

  // Simpan Pengaturan Limit Harian
  Future<ApiResult> saveLimitHarian({
    required String userId,
    required bool isAktif,
    required double jumlahLimit,
    required int ambangPersen,
    required bool notifPush,
  }) {
    return ApiClient.post('/limit-harian', body: {
      'is_aktif': isAktif,
      'jumlah_limit': jumlahLimit,
      'ambang_persen': ambangPersen,
      'notif_push': notifPush,
    });
  }

  // Cek apakah pengeluaran hari ini >= ambang limit
  Future<ApiResult> cekStatusLimitHarian(String userId) async {
    final data = await ambilDaftarTarget(userId);
    if (data['success'] != true) return {'mendekatiLimit': false};

    final bool isAktif = data['is_aktif'] ?? false;
    final bool notifPush = data['notif_push'] ?? true;
    final double limit = data['jumlah_limit'] ?? 100000.0;
    final int ambang = data['ambang_persen'] ?? 80;
    final double totalHariIni = data['pengeluaran_hari_ini'] ?? 0.0;

    if (!isAktif || limit <= 0) {
      return {'mendekatiLimit': false};
    }

    final double persen = (totalHariIni / limit) * 100;
    if (persen >= ambang) {
      return {
        'mendekatiLimit': true,
        'notifPush': notifPush,
        'persen': persen.round(),
        'totalHariIni': totalHariIni,
        'limit': limit,
        'sisaLimit': (limit - totalHariIni).clamp(0.0, double.infinity),
      };
    }
    return {'mendekatiLimit': false};
  }

  // Tambah Progres Nominal Terkumpul dari Detail Target
  Future<ApiResult> tambahProgresTarget({
    required int targetId,
    required double tambahanNominal,
  }) {
    return ApiClient.post('/target/$targetId/progres', body: {'tambahan_nominal': tambahanNominal});
  }
}

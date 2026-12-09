import '../models/catatan_keuangan.dart';
import '../utils/api_client.dart';
import '../utils/formatters.dart';

/// Catatan: identitas pengguna diambil server dari token login, jadi parameter `userId`
/// pada method di bawah tidak lagi dikirim ke server (dipertahankan agar pemanggil tidak berubah).
class CatatanController {
  final List<String> kategoriPengeluaran = [
    'Makanan & Minuman',
    'Transportasi',
    'Kebutuhan Harian / Pokok',
    'Hiburan / Gaya Hidup',
    'Kesehatan',
    'Pendidikan',
    'Fashion',
    'Lainnya',
  ];

  // 1. Ambil daftar transaksi user dari MySQL
  Future<List> fetchTransactions(String userId) async {
    final body = await ApiClient.get('/transaksi');
    if (body['success'] != true) return [];
    final List rawData = body['data'] is List ? body['data'] as List : [];
    return rawData.map((item) {
      return {
        'id': item['id'],
        'nama_catatan': item['nama_catatan'] ?? '',
        'jenis': item['jenis'] ?? 'Pengeluaran',
        'kategori': item['kategori'] ?? 'Lainnya',
        'jumlah': double.tryParse(item['jumlah'].toString()) ?? 0.0,
        'tanggal': DateTime.tryParse(item['tanggal'].toString()) ?? DateTime.now(),
        'deskripsi': item['deskripsi'] ?? '',
      };
    }).toList();
  }

  // 2. Validasi form input
  String? validateForm({
    required String namaCatatan,
    required String nominalText,
    required String jenis,
    String? kategori,
    required DateTime? tanggal,
  }) {
    if (namaCatatan.trim().isEmpty) {
      return 'Nama catatan wajib diisi!';
    }
    final double? jumlah = parseNominal(nominalText);
    if (jumlah == null || jumlah <= 0) {
      return 'Masukkan jumlah yang valid!';
    }
    if (jenis == 'Pengeluaran' && (kategori == null || kategori.isEmpty)) {
      return 'Pilih kategori pengeluaran terlebih dahulu!';
    }
    if (tanggal == null) {
      return 'Tanggal transaksi wajib dipilih!';
    }
    return null;
  }

  // 3. Simpan transaksi baru (& simpan ke preset jika dicentang)
  Future simpanClicked({
    required CatatanKeuangan catatanKeuangan,
    required String jenis,
    required String namaCatatan,
    required double jumlah,
    String? kategori,
    required DateTime tanggal,
    String? deskripsi,
    required bool isPreset,
    required int currentPresetCount,
  }) async {
    final body = await ApiClient.post('/transaksi', body: {
      'jenis': jenis,
      'nama_catatan': namaCatatan,
      'jumlah': jumlah,
      'kategori': jenis == 'Pemasukan' ? 'Pemasukan' : kategori,
      'tanggal': formatTanggalApi(tanggal),
      'deskripsi': deskripsi ?? '',
    });

    if (body['success'] != true) {
      return {
        'success': false,
        'message': body['message'] ?? 'Gagal menyimpan ke database.',
      };
    }

    catatanKeuangan.updateSaldoSetelahTransaksi(jenis, jumlah);

    bool presetDisimpan = false;
    if (isPreset && canAddPreset(currentPresetCount)) {
      presetDisimpan = await saveNewPreset(
        userId: catatanKeuangan.userId,
        namaCatatan: namaCatatan,
        jenis: jenis,
        jumlah: jumlah,
        kategori: kategori,
        deskripsi: deskripsi,
      );
    }

    final Map transaksiBaru = {
      'id': body['id'] ?? DateTime.now().millisecondsSinceEpoch,
      'nama_catatan': namaCatatan,
      'jenis': jenis,
      'jumlah': jumlah,
      'kategori': jenis == 'Pemasukan' ? 'Pemasukan' : kategori,
      'tanggal': tanggal,
      'deskripsi': deskripsi ?? '',
    };

    return {
      'success': true,
      'message': presetDisimpan
          ? 'Transaksi "$namaCatatan" disimpan & ditambahkan ke Preset!'
          : 'Transaksi "$namaCatatan" berhasil disimpan!',
      'data': transaksiBaru,
      'presetAdded': presetDisimpan,
    };
  }

  //=========================================================================
  // Edit & Delete Transaksi
  //=========================================================================

  Future<Map<String, dynamic>> simpanEdit({
    required int transaksiId,
    required String userId,
    required String jenisLama,
    required String jenisBaru,
    required String namaCatatan,
    required double jumlah,
    required String kategori,
    required DateTime tanggal,
    String? deskripsi,
  }) async {
    final tanggalStr = formatTanggalApi(tanggal);
    final body = await ApiClient.put('/transaksi/$transaksiId', body: {
      'jenis_lama': jenisLama,
      'jenis_baru': jenisBaru,
      'nama_catatan': namaCatatan,
      'jumlah': jumlah,
      'kategori': jenisBaru == 'Pemasukan' ? 'Pemasukan' : kategori,
      'tanggal': tanggalStr,
      'date': tanggalStr,
      'deskripsi': deskripsi ?? '',
    });
    if (body['success'] == true) {
      return {'success': true, 'message': body['message']};
    }
    return {'success': false, 'message': body['message'] ?? 'Gagal memperbarui transaksi'};
  }

  Future<Map<String, dynamic>> deleteTransaksi({
    required int transaksiId,
    required String jenis,
    required String userId,
  }) async {
    final body = await ApiClient.delete('/transaksi/$transaksiId', query: {'jenis': jenis});
    if (body['success'] == true) {
      return {'success': true, 'message': body['message']};
    }
    return {'success': false, 'message': body['message'] ?? 'Gagal menghapus transaksi'};
  }

  // ==============================================================
  // METHOD PRESET
  // ==============================================================

  bool canAddPreset(int currentPresetCount) => currentPresetCount < 10;
  void addPreset(Map transaksi) {}

  // 4. Ambil semua preset milik user dari MySQL
  Future<List> fetchPresets(String userId) async {
    final body = await ApiClient.get('/preset');
    if (body['success'] != true) return [];
    final List rawData = body['data'] is List ? body['data'] as List : [];
    return rawData.map((item) {
      return {
        'preset_id': item['preset_id'],
        'user_id': item['user_id'],
        'jenis': item['jenis'] ?? 'Pengeluaran',
        'nama_catatan': item['nama_catatan'] ?? '',
        'jumlah': double.tryParse(item['jumlah'].toString()) ?? 0.0,
        'kategori': item['kategori'] ?? 'Lainnya',
        'deskripsi': item['deskripsi'] ?? '',
      };
    }).toList();
  }

  // 5. Simpan preset baru ke MySQL. Mengembalikan true bila berhasil disimpan.
  Future<bool> saveNewPreset({
    required String userId,
    required String namaCatatan,
    required String jenis,
    required double jumlah,
    String? kategori,
    String? deskripsi,
  }) async {
    final body = await ApiClient.post('/preset', body: {
      'jenis': jenis,
      'nama_catatan': namaCatatan,
      'jumlah': jumlah,
      'kategori': jenis == 'Pemasukan' ? 'Pemasukan' : (kategori ?? 'Lainnya'),
      'deskripsi': deskripsi ?? '',
    });
    return body['success'] == true;
  }

  // 6. Eksekusi Input Cepat dari Preset
  Future executeQuickInput(int presetId) async {
    final body = await ApiClient.post('/preset/quick-input', body: {'preset_id': presetId});
    if (body['success'] == true && body['data'] is Map) {
      final item = body['data'];
      return {
        'success': true,
        'message': body['message'],
        'data': {
          'id': item['id'],
          'nama_catatan': item['nama_catatan'] ?? '',
          'jenis': item['jenis'],
          'kategori': item['kategori'],
          'jumlah': double.tryParse(item['jumlah'].toString()) ?? 0.0,
          'tanggal': DateTime.tryParse(item['tanggal'].toString()) ?? DateTime.now(),
          'deskripsi': item['deskripsi'] ?? '',
        },
      };
    }
    return {'success': false, 'message': body['message'] ?? 'Gagal input cepat'};
  }

  // 7. Edit Preset
  Future<bool> updatePreset({
    required int presetId,
    required String jenis,
    required String namaCatatan,
    required double jumlah,
    String? deskripsi,
  }) async {
    final body = await ApiClient.put('/preset/$presetId', body: {
      'jenis': jenis,
      'nama_catatan': namaCatatan,
      'jumlah': jumlah,
      'deskripsi': deskripsi ?? '',
    });
    return body['success'] == true;
  }

  // 8. Delete Preset
  Future<bool> deletePreset(int presetId) async {
    final body = await ApiClient.delete('/preset/$presetId');
    return body['success'] == true;
  }
}

import 'package:flutter_kodecatatankeuangan/controllers/catatan_controller.dart';
import 'package:flutter_kodecatatankeuangan/models/catatan_keuangan.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/server_palsu.dart';

void main() {
  late CatatanController c;

  setUp(() {
    resetApiClient();
    c = CatatanController();
  });
  tearDown(resetApiClient);

  group('validateForm', () {
    String? cek({
      String nama = 'Makan siang',
      String nominal = '25.000',
      String jenis = 'Pengeluaran',
      String? kategori = 'Makanan & Minuman',
      DateTime? tanggal,
    }) =>
        c.validateForm(
          namaCatatan: nama,
          nominalText: nominal,
          jenis: jenis,
          kategori: kategori,
          tanggal: tanggal ?? DateTime(2026, 12, 1),
        );

    test('form lengkap -> null', () => expect(cek(), isNull));

    test('nama kosong atau hanya spasi', () {
      expect(cek(nama: ''), 'Nama catatan wajib diisi!');
      expect(cek(nama: '   '), 'Nama catatan wajib diisi!');
    });

    test('nominal kosong, bukan angka, nol, atau negatif', () {
      for (final n in ['', 'abc', '0', '-5']) {
        expect(cek(nominal: n), 'Masukkan jumlah yang valid!', reason: 'nominal "$n"');
      }
    });

    test('pengeluaran wajib punya kategori; pemasukan tidak', () {
      expect(cek(kategori: null), 'Pilih kategori pengeluaran terlebih dahulu!');
      expect(cek(kategori: ''), 'Pilih kategori pengeluaran terlebih dahulu!');
      expect(cek(jenis: 'Pemasukan', kategori: null), isNull);
    });

    test('tanggal wajib', () {
      expect(
        c.validateForm(namaCatatan: 'x', nominalText: '1', jenis: 'Pemasukan', tanggal: null),
        'Tanggal transaksi wajib dipilih!',
      );
    });
  });

  group('preset', () {
    test('batas maksimal 10 preset', () {
      expect(c.canAddPreset(0), isTrue);
      expect(c.canAddPreset(9), isTrue);
      expect(c.canAddPreset(10), isFalse);
      expect(c.canAddPreset(11), isFalse);
    });
  });

  group('fetchTransactions', () {
    test('memetakan tipe data: jumlah double, tanggal DateTime', () async {
      final server = ServerPalsu.balas({
        'success': true,
        'data': [
          {'id': 3, 'nama_catatan': 'Gaji', 'jenis': 'Pemasukan', 'kategori': 'Pemasukan',
           'jumlah': '5000000.00', 'tanggal': '2026-12-01', 'deskripsi': null},
        ],
      });
      final hasil = await c.fetchTransactions('apa-pun');
      expect(server.terakhir.url.path.endsWith('/transaksi'), isTrue);
      expect(hasil.length, 1);
      expect(hasil.first['jumlah'], 5000000.0);
      expect(hasil.first['tanggal'], DateTime(2026, 12, 1));
      expect(hasil.first['deskripsi'], '');
    });

    test('gagal / data bukan list -> daftar kosong, tidak crash', () async {
      ServerPalsu.balas({'success': false, 'message': 'x'});
      expect(await c.fetchTransactions('U'), isEmpty);
      ServerPalsu.balas({'success': true, 'data': 'bukan list'});
      expect(await c.fetchTransactions('U'), isEmpty);
    });

    test('data kosong -> daftar kosong', () async {
      ServerPalsu.balas({'success': true, 'data': []});
      expect(await c.fetchTransactions('U'), isEmpty);
    });
  });

  group('simpanClicked', () {
    final tanggal = DateTime(2026, 12, 9);

    test('pemasukan: kategori dipaksa "Pemasukan", tanggal diformat, saldo model bertambah', () async {
      final server = ServerPalsu.balas({'success': true, 'id': 42});
      final catatan = CatatanKeuangan(userId: 'USR-1');
      final hasil = await c.simpanClicked(
        catatanKeuangan: catatan, jenis: 'Pemasukan', namaCatatan: 'Gaji', jumlah: 100000,
        kategori: 'Apa saja', tanggal: tanggal, isPreset: false, currentPresetCount: 0,
      );
      expect(hasil['success'], isTrue);
      expect(hasil['data']['id'], 42);
      expect(server.terakhir.method, 'POST');
      expect(server.bodyTerakhir['kategori'], 'Pemasukan');
      expect(server.bodyTerakhir['tanggal'], '2026-12-09');
      expect(catatan.saldo, 100000.0);
    });

    test('pengeluaran mengurangi saldo dan mengirim kategori terpilih', () async {
      final server = ServerPalsu.balas({'success': true, 'id': 1});
      final catatan = CatatanKeuangan(userId: 'U', totalPemasukan: 100000);
      await c.simpanClicked(
        catatanKeuangan: catatan, jenis: 'Pengeluaran', namaCatatan: 'Makan', jumlah: 30000,
        kategori: 'Makanan & Minuman', tanggal: tanggal, isPreset: false, currentPresetCount: 0,
      );
      expect(server.bodyTerakhir['kategori'], 'Makanan & Minuman');
      expect(catatan.saldo, 70000.0);
    });

    test('gagal di server: saldo model TIDAK berubah, pesan server diteruskan', () async {
      ServerPalsu.balas({'success': false, 'message': 'Jumlah harus lebih dari 0!'}, status: 400);
      final catatan = CatatanKeuangan(userId: 'U');
      final hasil = await c.simpanClicked(
        catatanKeuangan: catatan, jenis: 'Pengeluaran', namaCatatan: 'x', jumlah: 1,
        kategori: 'Lainnya', tanggal: tanggal, isPreset: false, currentPresetCount: 0,
      );
      expect(hasil['success'], isFalse);
      expect(hasil['message'], 'Jumlah harus lebih dari 0!');
      expect(catatan.saldo, 0.0);
    });

    test('isPreset: setelah transaksi tersimpan, preset juga dikirim (2 request berurutan)', () async {
      final server = ServerPalsu.balas({'success': true, 'id': 5});
      final hasil = await c.simpanClicked(
        catatanKeuangan: CatatanKeuangan(userId: 'U'), jenis: 'Pengeluaran', namaCatatan: 'Kopi', jumlah: 15000,
        kategori: 'Makanan & Minuman', tanggal: tanggal, isPreset: true, currentPresetCount: 3,
      );
      expect(server.permintaan.length, 2);
      expect(server.permintaan[0].url.path.endsWith('/transaksi'), isTrue);
      expect(server.permintaan[1].url.path.endsWith('/preset'), isTrue);
      expect(hasil['presetAdded'], isTrue);
      expect(hasil['message'], contains('ditambahkan ke Preset'));
    });

    test('isPreset tetapi sudah 10 preset: transaksi tetap tersimpan, preset TIDAK dikirim', () async {
      final server = ServerPalsu.balas({'success': true, 'id': 5});
      final hasil = await c.simpanClicked(
        catatanKeuangan: CatatanKeuangan(userId: 'U'), jenis: 'Pengeluaran', namaCatatan: 'Kopi', jumlah: 15000,
        kategori: 'Lainnya', tanggal: tanggal, isPreset: true, currentPresetCount: 10,
      );
      expect(server.permintaan.length, 1);
      expect(hasil['success'], isTrue);
      expect(hasil['presetAdded'], isFalse);
    });
  });

  group('edit & hapus transaksi', () {
    test('simpanEdit: PUT /transaksi/<id> membawa jenis lama & baru; pemasukan memaksa kategori', () async {
      final server = ServerPalsu.balas({'success': true, 'message': 'Transaksi berhasil diperbarui!'});
      final hasil = await c.simpanEdit(
        transaksiId: 8, userId: 'U', jenisLama: 'Pengeluaran', jenisBaru: 'Pemasukan',
        namaCatatan: 'Bonus', jumlah: 20000, kategori: 'Lainnya', tanggal: DateTime(2026, 3, 5),
      );
      expect(hasil['success'], isTrue);
      expect(server.terakhir.method, 'PUT');
      expect(server.terakhir.url.path.endsWith('/transaksi/8'), isTrue);
      expect(server.bodyTerakhir['jenis_lama'], 'Pengeluaran');
      expect(server.bodyTerakhir['jenis_baru'], 'Pemasukan');
      expect(server.bodyTerakhir['kategori'], 'Pemasukan');
      expect(server.bodyTerakhir['tanggal'], '2026-03-05');
      expect(server.bodyTerakhir['date'], '2026-03-05');
    });

    test('simpanEdit gagal: pesan server diteruskan', () async {
      ServerPalsu.balas({'success': false, 'message': 'Transaksi tidak ditemukan!'}, status: 404);
      final hasil = await c.simpanEdit(
        transaksiId: 1, userId: 'U', jenisLama: 'Pemasukan', jenisBaru: 'Pemasukan',
        namaCatatan: 'x', jumlah: 1, kategori: 'Pemasukan', tanggal: DateTime(2026, 1, 1),
      );
      expect(hasil['success'], isFalse);
      expect(hasil['message'], 'Transaksi tidak ditemukan!');
    });

    test('deleteTransaksi: DELETE /transaksi/<id>?jenis=...', () async {
      final server = ServerPalsu.balas({'success': true, 'message': 'Transaksi berhasil dihapus!'});
      final hasil = await c.deleteTransaksi(transaksiId: 9, jenis: 'Pemasukan', userId: 'U');
      expect(hasil['success'], isTrue);
      expect(server.terakhir.method, 'DELETE');
      expect(server.terakhir.url.path.endsWith('/transaksi/9'), isTrue);
      expect(server.terakhir.url.queryParameters, {'jenis': 'Pemasukan'});
    });
  });

  group('quick input & preset CRUD', () {
    test('executeQuickInput sukses: data dipetakan ke tipe aplikasi', () async {
      final server = ServerPalsu.balas({
        'success': true,
        'message': 'Input cepat berhasil',
        'data': {'id': 4, 'nama_catatan': 'Kopi', 'jenis': 'Pengeluaran', 'kategori': 'Lainnya',
                 'jumlah': 15000, 'tanggal': '2026-12-09', 'deskripsi': ''},
      });
      final hasil = await c.executeQuickInput(7);
      expect(server.terakhir.url.path.endsWith('/preset/quick-input'), isTrue);
      expect(server.bodyTerakhir, {'preset_id': 7});
      expect(hasil['success'], isTrue);
      expect(hasil['data']['jumlah'], 15000.0);
      expect(hasil['data']['tanggal'], DateTime(2026, 12, 9));
    });

    test('executeQuickInput preset milik orang lain / tidak ada -> gagal', () async {
      ServerPalsu.balas({'success': false, 'message': 'Preset tidak ditemukan!'}, status: 404);
      final hasil = await c.executeQuickInput(999);
      expect(hasil['success'], isFalse);
      expect(hasil['message'], 'Preset tidak ditemukan!');
    });

    test('fetchPresets memetakan jumlah ke double', () async {
      ServerPalsu.balas({'success': true, 'data': [
        {'preset_id': 1, 'user_id': 'U', 'jenis': 'Pengeluaran', 'nama_catatan': 'Kopi', 'jumlah': '15000.00'},
      ]});
      final hasil = await c.fetchPresets('U');
      expect(hasil.first['jumlah'], 15000.0);
      expect(hasil.first['kategori'], 'Lainnya');
    });

    test('saveNewPreset: kategori pemasukan dipaksa, pengeluaran tanpa kategori -> Lainnya', () async {
      final server = ServerPalsu.balas({'success': true});
      expect(await c.saveNewPreset(userId: 'U', namaCatatan: 'Gaji', jenis: 'Pemasukan', jumlah: 1, kategori: 'x'), isTrue);
      expect(server.bodyTerakhir['kategori'], 'Pemasukan');
      await c.saveNewPreset(userId: 'U', namaCatatan: 'Kopi', jenis: 'Pengeluaran', jumlah: 1);
      expect(server.bodyTerakhir['kategori'], 'Lainnya');
    });

    test('updatePreset / deletePreset mengembalikan true-false sesuai respons', () async {
      ServerPalsu.balas({'success': true});
      expect(await c.updatePreset(presetId: 1, jenis: 'Pengeluaran', namaCatatan: 'x', jumlah: 1), isTrue);
      expect(await c.deletePreset(1), isTrue);
      ServerPalsu.balas({'success': false}, status: 404);
      expect(await c.updatePreset(presetId: 1, jenis: 'Pengeluaran', namaCatatan: 'x', jumlah: 1), isFalse);
      expect(await c.deletePreset(1), isFalse);
    });
  });
}

import 'package:flutter_kodecatatankeuangan/controllers/target_controller.dart';
import 'package:flutter_kodecatatankeuangan/models/target_keuangan.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/server_palsu.dart';

/// Balasan GET /target dari backend.
Map<String, dynamic> _balasanTarget({
  Object? isAktif = 1,
  Object? limit = '100000.00',
  Object? ambang = 80,
  Object? notif = 1,
  Object? hariIni = 0,
  List<Map<String, dynamic>> targets = const [],
}) =>
    {
      'success': true,
      'targets': targets,
      'limit_harian': {'is_aktif': isAktif, 'jumlah_limit': limit, 'ambang_persen': ambang, 'notif_push': notif},
      'pengeluaran_hari_ini': hariIni,
    };

void main() {
  late TargetController c;

  setUp(() {
    resetApiClient();
    c = TargetController();
  });
  tearDown(resetApiClient);

  group('validasiDataTarget', () {
    String? cek({String nama = 'Laptop', String nominal = '5.000.000', DateTime? tenggat, String? terkumpul}) =>
        c.validasiDataTarget(
          namaTarget: nama, nominalText: nominal, tenggat: tenggat ?? DateTime(2027, 1, 1), terkumpulText: terkumpul);

    test('valid -> null', () {
      expect(cek(), isNull);
      expect(cek(terkumpul: '250.000'), isNull);
      expect(cek(terkumpul: ''), isNull);
    });

    test('nama, nominal, tenggat wajib', () {
      expect(cek(nama: ' '), 'Data belum lengkap, mohon isi nama target');
      expect(cek(nominal: ''), 'Data belum lengkap, mohon isi jumlah target dengan valid');
      expect(cek(nominal: '0'), 'Data belum lengkap, mohon isi jumlah target dengan valid');
      expect(cek(nominal: '-1'), 'Data belum lengkap, mohon isi jumlah target dengan valid');
      expect(
        c.validasiDataTarget(namaTarget: 'x', nominalText: '1', tenggat: null),
        'Data belum lengkap, mohon isi tenggat',
      );
    });

    test('nominal terkumpul tidak boleh negatif / tidak valid', () {
      expect(cek(terkumpul: '-5'), 'Nominal terkumpul tidak boleh bernilai negatif');
      expect(cek(terkumpul: 'abc'), 'Nominal terkumpul tidak boleh bernilai negatif');
    });
  });

  group('ambilDaftarTarget', () {
    test('memetakan target dan pengaturan limit harian', () async {
      final server = ServerPalsu.balas(_balasanTarget(hariIni: 15000, targets: [
        {'target_id': 1, 'user_id': 'U', 'jenis': 'Tabungan', 'nama_target': 'Laptop',
         'nominal_target': '1000000.00', 'nominal_terkumpul': '250000.00', 'tenggat': '2027-12-31'},
      ]));
      final hasil = await c.ambilDaftarTarget('U');
      expect(server.terakhir.url.path.endsWith('/target'), isTrue);
      expect(hasil['success'], isTrue);
      expect((hasil['targets'] as List).first, isA<TargetKeuangan>());
      expect(hasil['is_aktif'], isTrue);
      expect(hasil['jumlah_limit'], 100000.0);
      expect(hasil['ambang_persen'], 80);
      expect(hasil['pengeluaran_hari_ini'], 15000.0);
    });

    test('server gagal -> success false dan daftar target kosong', () async {
      ServerPalsu.balas({'success': false, 'message': 'x'}, status: 500);
      final hasil = await c.ambilDaftarTarget('U');
      expect(hasil['success'], isFalse);
      expect(hasil['targets'], isEmpty);
    });
  });

  group('cekStatusLimitHarian (peringatan limit pengeluaran)', () {
    test('limit tidak aktif -> tidak ada peringatan walau pengeluaran besar', () async {
      ServerPalsu.balas(_balasanTarget(isAktif: 0, hariIni: 999999));
      expect((await c.cekStatusLimitHarian('U'))['mendekatiLimit'], isFalse);
    });

    test('di bawah ambang 80% -> aman', () async {
      ServerPalsu.balas(_balasanTarget(hariIni: 79999));
      expect((await c.cekStatusLimitHarian('U'))['mendekatiLimit'], isFalse);
    });

    test('tepat di ambang 80% -> peringatan dengan persen dan sisa limit', () async {
      ServerPalsu.balas(_balasanTarget(hariIni: 80000));
      final hasil = await c.cekStatusLimitHarian('U');
      expect(hasil['mendekatiLimit'], isTrue);
      expect(hasil['persen'], 80);
      expect(hasil['sisaLimit'], 20000.0);
      expect(hasil['notifPush'], isTrue);
    });

    test('melewati limit -> sisa limit dikunci 0 (tidak negatif)', () async {
      ServerPalsu.balas(_balasanTarget(hariIni: 150000));
      final hasil = await c.cekStatusLimitHarian('U');
      expect(hasil['mendekatiLimit'], isTrue);
      expect(hasil['persen'], 150);
      expect(hasil['sisaLimit'], 0.0);
    });

    test('limit bernilai 0 -> tidak ada pembagian dengan nol', () async {
      ServerPalsu.balas(_balasanTarget(limit: '0', hariIni: 5000));
      expect((await c.cekStatusLimitHarian('U'))['mendekatiLimit'], isFalse);
    });

    test('notifikasi push dimatikan pengguna tetap terbaca', () async {
      ServerPalsu.balas(_balasanTarget(hariIni: 90000, notif: 0));
      final hasil = await c.cekStatusLimitHarian('U');
      expect(hasil['mendekatiLimit'], isTrue);
      expect(hasil['notifPush'], isFalse);
    });

    test('server gagal -> tidak ada peringatan (tidak crash)', () async {
      ServerPalsu.balas({'success': false}, status: 500);
      expect((await c.cekStatusLimitHarian('U'))['mendekatiLimit'], isFalse);
    });
  });

  group('permintaan ke server', () {
    test('simpanTarget: POST /target, tenggat diformat, batasi_harian terkirim', () async {
      final server = ServerPalsu.balas({'success': true, 'target_id': 3});
      await c.simpanTarget(
        userId: 'U', jenis: 'Tabungan', namaTarget: 'Laptop', nominalTarget: 5000000,
        tenggat: DateTime(2027, 3, 8), batasiHarian: true,
      );
      expect(server.terakhir.method, 'POST');
      expect(server.bodyTerakhir['tenggat'], '2027-03-08');
      expect(server.bodyTerakhir['batasi_harian'], true);
      expect(server.bodyTerakhir.containsKey('user_id'), isFalse); // identitas dari token, bukan body
    });

    test('tambahProgresTarget: POST /target/<id>/progres', () async {
      final server = ServerPalsu.balas({'success': true});
      await c.tambahProgresTarget(targetId: 4, tambahanNominal: 250000);
      expect(server.terakhir.url.path.endsWith('/target/4/progres'), isTrue);
      expect(server.bodyTerakhir, {'tambahan_nominal': 250000});
    });

    test('updateTarget (PUT) dan deleteTarget (DELETE)', () async {
      final server = ServerPalsu.balas({'success': true});
      await c.updateTarget(
        targetId: 4, jenis: 'Tabungan', namaTarget: 'x', nominalTarget: 10, nominalTerkumpul: 1,
        tenggat: DateTime(2027, 1, 2),
      );
      expect(server.terakhir.method, 'PUT');
      expect(server.terakhir.url.path.endsWith('/target/4'), isTrue);
      await c.deleteTarget(4);
      expect(server.terakhir.method, 'DELETE');
    });

    test('saveLimitHarian: POST /limit-harian', () async {
      final server = ServerPalsu.balas({'success': true});
      await c.saveLimitHarian(userId: 'U', isAktif: true, jumlahLimit: 20000, ambangPersen: 50, notifPush: false);
      expect(server.terakhir.url.path.endsWith('/limit-harian'), isTrue);
      expect(server.bodyTerakhir, {'is_aktif': true, 'jumlah_limit': 20000, 'ambang_persen': 50, 'notif_push': false});
    });
  });
}

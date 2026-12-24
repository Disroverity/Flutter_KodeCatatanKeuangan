import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_kodecatatankeuangan/controllers/laporan_controller.dart';
import 'package:flutter_kodecatatankeuangan/utils/berkas_penyimpan.dart';
import 'package:flutter_test/flutter_test.dart';

/// Penyimpan palsu: mencatat berkas yang akan disimpan dan mengembalikan [status].
class _PenyimpanPalsu {
  _PenyimpanPalsu([this.status = HasilSimpan.tersimpan]);

  final HasilSimpan status;
  final List<String> nama = [];
  final List<Uint8List> isi = [];

  Future<HasilSimpan> panggil(String namaBerkas, Uint8List bytes) async {
    nama.add(namaBerkas);
    isi.add(bytes);
    return status;
  }
}

const _label = '1/12/2026 - 23/12/2026';

final _transaksi = [
  {
    'id': 1,
    'tanggal': '2026-12-01',
    'jenis': 'Pengeluaran',
    'kategori': 'Makanan & Minuman',
    'nama_catatan': 'Makan Siang',
    'jumlah': 50000,
    'deskripsi': 'Warteg, dekat kampus',
  },
  {
    'id': 2,
    'tanggal': '2026-12-02',
    'jenis': 'Pemasukan',
    'kategori': 'Pemasukan',
    'nama_catatan': '=HYPERLINK("http://contoh")',
    'jumlah': 1000000,
    'deskripsi': null,
  },
];

void main() {
  group('namaBerkasAman', () {
    test('tanda / dan spasi pada label tanggal diganti _', () {
      expect(namaBerkasAman(_label), '1_12_2026_-_23_12_2026');
      expect(namaBerkasAman('Bulan ini'), 'Bulan_ini');
    });

    test('label kosong atau hanya simbol tetap menghasilkan nama', () {
      expect(namaBerkasAman(''), 'laporan');
      expect(namaBerkasAman('///'), '_');
    });
  });

  group('LaporanController.exportToCSV', () {
    test('menyimpan satu berkas .csv dengan nama yang aman', () async {
      final penyimpan = _PenyimpanPalsu();
      final controller = LaporanController(penyimpan: penyimpan.panggil);

      final hasil = await controller.exportToCSV(
        transaksi: _transaksi,
        periodeLabel: _label,
      );

      expect(penyimpan.nama, hasLength(1));
      expect(penyimpan.nama.single, hasil.namaBerkas);
      expect(hasil.namaBerkas, 'Laporan_Keuangan_1_12_2026_-_23_12_2026.csv');
      expect(hasil.namaBerkas.contains('/'), isFalse);
      expect(hasil.tersimpan, isTrue);
    });

    test('isi CSV: header, baris data, dan sel teks diamankan', () async {
      final penyimpan = _PenyimpanPalsu();
      final controller = LaporanController(penyimpan: penyimpan.panggil);

      await controller.exportToCSV(transaksi: _transaksi, periodeLabel: _label);

      final baris = utf8.decode(penyimpan.isi.single).trim().split('\n');
      expect(baris.first, 'ID,Tanggal,Jenis,Kategori,Nama Catatan,Nominal,Deskripsi');
      expect(baris, hasLength(3));
      // Deskripsi mengandung koma -> dikutip.
      expect(baris[1], contains('"Warteg, dekat kampus"'));
      // Awalan "=" dinetralkan agar tidak dibaca Excel sebagai rumus.
      expect(baris[2], contains("'=HYPERLINK"));
    });

    test('tanpa transaksi tetap menghasilkan berkas berisi header saja', () async {
      final penyimpan = _PenyimpanPalsu();
      final controller = LaporanController(penyimpan: penyimpan.panggil);

      await controller.exportToCSV(transaksi: const [], periodeLabel: 'Bulan ini');

      expect(penyimpan.nama.single, 'Laporan_Keuangan_Bulan_ini.csv');
      expect(utf8.decode(penyimpan.isi.single).trim().split('\n'), hasLength(1));
    });

    test('status dibatalkan diteruskan apa adanya', () async {
      final penyimpan = _PenyimpanPalsu(HasilSimpan.dibatalkan);
      final controller = LaporanController(penyimpan: penyimpan.panggil);

      final hasil = await controller.exportToCSV(
        transaksi: _transaksi,
        periodeLabel: _label,
      );

      expect(hasil.status, HasilSimpan.dibatalkan);
      expect(hasil.tersimpan, isFalse);
    });

    test('status gagal diteruskan apa adanya', () async {
      final penyimpan = _PenyimpanPalsu(HasilSimpan.gagal);
      final controller = LaporanController(penyimpan: penyimpan.panggil);

      final hasil = await controller.exportToCSV(
        transaksi: _transaksi,
        periodeLabel: _label,
      );

      expect(hasil.status, HasilSimpan.gagal);
      expect(hasil.tersimpan, isFalse);
    });
  });

  group('LaporanController.exportToPDF', () {
    test('menyimpan satu berkas .pdf yang valid', () async {
      final penyimpan = _PenyimpanPalsu();
      final controller = LaporanController(penyimpan: penyimpan.panggil);

      final hasil = await controller.exportToPDF(
        totalPemasukan: 1000000,
        totalPengeluaran: 50000,
        saldo: 950000,
        kategoriPengeluaran: const {'Makanan & Minuman': 50000.0},
        transaksi: _transaksi,
        auditLogs: const [
          {
            'waktu_format': '23 Des 2026 - 10:00:00',
            'aksi': 'Tambah Transaksi',
            'detail': 'Makan Siang',
          },
        ],
        periodeLabel: _label,
      );

      expect(hasil.namaBerkas, 'Ringkasan_Keuangan_1_12_2026_-_23_12_2026.pdf');
      expect(hasil.tersimpan, isTrue);
      expect(penyimpan.nama.single, hasil.namaBerkas);
      // Setiap berkas PDF diawali tanda %PDF.
      expect(String.fromCharCodes(penyimpan.isi.single.take(4)), '%PDF');
    });

    test('data kosong tetap menghasilkan PDF dan status dibatalkan diteruskan', () async {
      final penyimpan = _PenyimpanPalsu(HasilSimpan.dibatalkan);
      final controller = LaporanController(penyimpan: penyimpan.panggil);

      final hasil = await controller.exportToPDF(
        totalPemasukan: 0,
        totalPengeluaran: 0,
        saldo: 0,
        kategoriPengeluaran: const {},
        transaksi: const [],
        auditLogs: const [],
        periodeLabel: 'Hari ini',
      );

      expect(hasil.namaBerkas, 'Ringkasan_Keuangan_Hari_ini.pdf');
      expect(hasil.status, HasilSimpan.dibatalkan);
      expect(String.fromCharCodes(penyimpan.isi.single.take(4)), '%PDF');
    });
  });
}

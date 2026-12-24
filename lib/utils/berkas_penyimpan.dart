import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

/// Hasil penyimpanan sebuah berkas lewat dialog "Simpan sebagai".
enum HasilSimpan { tersimpan, dibatalkan, gagal }

/// Hasil ekspor laporan: nama berkas yang dibuat beserta status penyimpanannya.
class HasilEkspor {
  const HasilEkspor({required this.namaBerkas, required this.status});

  final String namaBerkas;
  final HasilSimpan status;

  bool get tersimpan => status == HasilSimpan.tersimpan;
}

/// Fungsi penyimpan berkas. Dibuat sebagai tipe agar mudah diganti pada pengujian.
typedef PenyimpanBerkas = Future<HasilSimpan> Function(
  String namaBerkas,
  Uint8List bytes,
);

/// Membuka dialog "Simpan sebagai" milik sistem sehingga pengguna memilih sendiri
/// foldernya (mis. Downloads). Di Android dialog ini memakai Storage Access Framework,
/// jadi tidak membutuhkan izin penyimpanan tambahan.
///
/// * [HasilSimpan.tersimpan]  : berkas ditulis ke lokasi pilihan pengguna.
/// * [HasilSimpan.dibatalkan] : pengguna menutup dialog tanpa memilih lokasi.
/// * [HasilSimpan.gagal]      : terjadi kesalahan saat membuka dialog atau menulis berkas.
Future<HasilSimpan> simpanBerkasDenganDialog(
  String namaBerkas,
  Uint8List bytes,
) async {
  try {
    final lokasi = await FilePicker.platform.saveFile(
      dialogTitle: 'Simpan laporan',
      fileName: namaBerkas,
      bytes: bytes,
    );
    // Di web, file_picker memulai unduhan lewat browser lalu SELALU mengembalikan null
    // (path berkas dan pembatalan tidak bisa diketahui). Karena itu null di web
    // tidak boleh dianggap "dibatalkan"; unduhan sudah dimulai.
    if (kIsWeb) return HasilSimpan.tersimpan;
    return lokasi == null ? HasilSimpan.dibatalkan : HasilSimpan.tersimpan;
  } catch (_) {
    return HasilSimpan.gagal;
  }
}

/// Mengubah label periode (mis. "1/12/2026 - 23/12/2026") menjadi potongan nama berkas
/// yang aman: tanda "/" dan karakter lain yang tidak boleh ada pada nama berkas diganti "_".
String namaBerkasAman(String label) {
  final aman = label.trim().replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
  return aman.isEmpty ? 'laporan' : aman;
}

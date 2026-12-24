// Format & parsing yang dipakai bersama oleh seluruh aplikasi.

/// Mengubah angka menjadi teks rupiah, mis. 1500000 -> "Rp 1.500.000", -2500 -> "-Rp 2.500".
/// Pecahan dipotong (bukan dibulatkan), sama seperti perilaku sebelumnya.
String formatRupiah(num value) {
  if (value is double && !value.isFinite) return 'Rp 0';
  final nilai = value.abs().toInt();
  final negatif = value < 0 && nilai != 0;
  return '${negatif ? '-' : ''}Rp ${_pisahRibuan(nilai)}';
}

/// Mengubah angka menjadi teks dengan titik pemisah ribuan tanpa awalan "Rp",
/// untuk mengisi kolom input nominal: 1500000 -> "1.500.000". Pecahan dipotong;
/// nilai negatif atau tak hingga dianggap 0.
String formatRibuan(num value) {
  if (value is double && !value.isFinite) return '0';
  return _pisahRibuan(value < 0 ? 0 : value.toInt());
}

String _pisahRibuan(int nilai) => nilai.toString().replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => '.',
    );

/// Format tanggal untuk API: yyyy-MM-dd (memakai tanggal lokal perangkat).
String formatTanggalApi(DateTime d) {
  String dua(int n) => n.toString().padLeft(2, '0');
  return '${d.year.toString().padLeft(4, '0')}-${dua(d.month)}-${dua(d.day)}';
}

/// Mengubah teks input nominal ("1.500.000" / "1,500,000") menjadi angka, atau null bila tidak valid.
double? parseNominal(String? teks) {
  if (teks == null) return null;
  return double.tryParse(teks.replaceAll('.', '').replaceAll(',', '').trim());
}

/// Membuat satu sel CSV yang aman: dikutip bila mengandung koma/kutip/baris baru, dan diawali
/// tanda petik tunggal bila berawalan = + - @ (mencegah "formula injection" saat dibuka di Excel).
/// Pakai untuk kolom TEKS saja (nama, kategori, deskripsi), bukan kolom angka.
String escapeCsv(Object? nilai) {
  var teks = (nilai ?? '').toString();
  if (teks.isNotEmpty && '=+-@\t\r'.contains(teks[0])) teks = "'$teks";
  if (teks.contains(RegExp(r'[",\n\r]'))) {
    teks = '"${teks.replaceAll('"', '""')}"';
  }
  return teks;
}

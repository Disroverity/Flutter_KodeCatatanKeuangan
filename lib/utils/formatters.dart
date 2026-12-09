/// Format & parsing yang dipakai bersama oleh seluruh aplikasi.

/// Mengubah angka menjadi teks rupiah, mis. 1500000 -> "Rp 1.500.000", -2500 -> "-Rp 2.500".
/// Pecahan dipotong (bukan dibulatkan), sama seperti perilaku sebelumnya.
String formatRupiah(num value) {
  if (value is double && !value.isFinite) return 'Rp 0';
  final nilai = value.abs().toInt();
  final negatif = value < 0 && nilai != 0;
  final dipisah = nilai.toString().replaceAllMapped(
        RegExp(r'\B(?=(\d{3})+(?!\d))'),
        (_) => '.',
      );
  return '${negatif ? '-' : ''}Rp $dipisah';
}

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

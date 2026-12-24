import 'package:flutter/services.dart';

/// Memformat input nominal secara langsung dengan titik pemisah ribuan,
/// mis. 1000 -> "1.000", 29283134 -> "29.283.134".
///
/// Aturan:
/// * hanya angka yang diterima (huruf, spasi, titik, dan koma yang diketik dibuang);
/// * nol di depan dibuang ("01937719" -> "1.937.719"), kecuali bila isinya hanya "0";
/// * kursor tetap berada di sebelah angka yang sama setelah titik disisipkan;
/// * bila hasilnya melebihi [maxDigits] angka, perubahan ditolak.
///
/// Teks yang dihasilkan tetap dapat dibaca oleh `parseNominal()` karena titik dibuang di sana.
class RibuanInputFormatter extends TextInputFormatter {
  const RibuanInputFormatter({this.maxDigits = 13});

  /// Jumlah angka maksimum (tanpa titik). Bawaan 13 = sampai 9.999.999.999.999.
  final int maxDigits;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final teks = newValue.text;
    final kursor = newValue.selection.isValid
        ? newValue.selection.extentOffset.clamp(0, teks.length)
        : teks.length;

    // 1. Ambil angka saja dan hitung berapa angka yang berada di kiri kursor.
    final angka = StringBuffer();
    var angkaDiKiriKursor = 0;
    for (var i = 0; i < teks.length; i++) {
      final kode = teks.codeUnitAt(i);
      if (kode >= 48 && kode <= 57) {
        angka.writeCharCode(kode);
        if (i < kursor) angkaDiKiriKursor++;
      }
    }

    // 2. Buang nol di depan (tetapi sisakan satu "0" bila semuanya nol).
    final mentah = angka.toString();
    final bersih = mentah.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    angkaDiKiriKursor -= mentah.length - bersih.length;
    if (angkaDiKiriKursor < 0) angkaDiKiriKursor = 0;

    if (bersih.length > maxDigits) return oldValue;
    if (bersih.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // 3. Sisipkan titik tiap tiga angka dari belakang, sambil mencari posisi kursor baru.
    final hasil = StringBuffer();
    var posisiKursor = 0;
    var angkaDitulis = 0;
    for (var i = 0; i < bersih.length; i++) {
      final sisa = bersih.length - i;
      if (i > 0 && sisa % 3 == 0) hasil.write('.');
      hasil.write(bersih[i]);
      angkaDitulis++;
      if (angkaDitulis == angkaDiKiriKursor) posisiKursor = hasil.length;
    }

    return TextEditingValue(
      text: hasil.toString(),
      selection: TextSelection.collapsed(offset: posisiKursor),
    );
  }
}

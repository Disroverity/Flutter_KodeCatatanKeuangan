import 'package:flutter_kodecatatankeuangan/utils/formatters.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('formatRupiah', () {
    test('angka kecil tanpa pemisah ribuan', () {
      expect(formatRupiah(0), 'Rp 0');
      expect(formatRupiah(7), 'Rp 7');
      expect(formatRupiah(999), 'Rp 999');
    });

    test('pemisah ribuan memakai titik', () {
      expect(formatRupiah(1000), 'Rp 1.000');
      expect(formatRupiah(10000), 'Rp 10.000');
      expect(formatRupiah(1234567), 'Rp 1.234.567');
      expect(formatRupiah(999999999999), 'Rp 999.999.999.999');
    });

    test('menerima double dan MEMOTONG pecahan (bukan membulatkan)', () {
      expect(formatRupiah(1500.75), 'Rp 1.500');
      expect(formatRupiah(1999.99), 'Rp 1.999');
    });

    test('angka negatif: tanda minus di depan "Rp" (regresi bug saldo negatif 6 digit)', () {
      expect(formatRupiah(-500), '-Rp 500');
      expect(formatRupiah(-123456), '-Rp 123.456');
      expect(formatRupiah(-1234567.0), '-Rp 1.234.567');
    });

    test('nilai negatif di bawah 1 rupiah tidak menampilkan minus', () {
      expect(formatRupiah(-0.4), 'Rp 0');
    });

    test('NaN dan tak hingga tidak membuat aplikasi crash', () {
      expect(formatRupiah(double.nan), 'Rp 0');
      expect(formatRupiah(double.infinity), 'Rp 0');
      expect(formatRupiah(double.negativeInfinity), 'Rp 0');
    });
  });

  group('formatTanggalApi', () {
    test('format yyyy-MM-dd dengan nol di depan', () {
      expect(formatTanggalApi(DateTime(2026, 3, 5)), '2026-03-05');
      expect(formatTanggalApi(DateTime(2026, 12, 31)), '2026-12-31');
    });

    test('jam diabaikan', () {
      expect(formatTanggalApi(DateTime(2026, 1, 9, 23, 59, 59)), '2026-01-09');
    });
  });

  group('parseNominal', () {
    test('titik dan koma dianggap pemisah ribuan', () {
      expect(parseNominal('1.500.000'), 1500000.0);
      expect(parseNominal('1,500,000'), 1500000.0);
      expect(parseNominal('25000'), 25000.0);
    });

    test('spasi di pinggir diabaikan', () {
      expect(parseNominal('  25000  '), 25000.0);
    });

    test('input kosong atau tidak valid menghasilkan null', () {
      expect(parseNominal(null), isNull);
      expect(parseNominal(''), isNull);
      expect(parseNominal('   '), isNull);
      expect(parseNominal('abc'), isNull);
      expect(parseNominal('12a'), isNull);
    });

    test('nol dan negatif tetap terbaca (validasi "harus > 0" dilakukan pemanggil)', () {
      expect(parseNominal('0'), 0.0);
      expect(parseNominal('-5'), -5.0);
    });
  });

  group('escapeCsv', () {
    test('teks biasa tidak diubah', () {
      expect(escapeCsv('Makan siang'), 'Makan siang');
    });

    test('null menjadi string kosong', () {
      expect(escapeCsv(null), '');
    });

    test('koma, kutip, dan baris baru membuat sel dikutip', () {
      expect(escapeCsv('Nasi, ayam'), '"Nasi, ayam"');
      expect(escapeCsv('dia bilang "enak"'), '"dia bilang ""enak"""');
      expect(escapeCsv('baris1\nbaris2'), '"baris1\nbaris2"');
    });

    test('awalan = + - @ dinetralkan (formula injection)', () {
      expect(escapeCsv('=1+1'), "'=1+1");
      expect(escapeCsv('+62812'), "'+62812");
      expect(escapeCsv('-5'), "'-5");
      expect(escapeCsv('@SUM(A1)'), "'@SUM(A1)");
    });

    test('formula berbahaya yang juga mengandung koma: dinetralkan lalu dikutip', () {
      expect(escapeCsv('=HYPERLINK("http://x","klik")'), '"\'=HYPERLINK(""http://x"",""klik"")"');
    });
  });
}

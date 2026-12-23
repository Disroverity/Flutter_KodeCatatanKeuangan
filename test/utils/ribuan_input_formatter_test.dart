import 'package:flutter_kodecatatankeuangan/utils/formatters.dart';
import 'package:flutter_kodecatatankeuangan/utils/ribuan_input_formatter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

TextEditingValue _ketik(String teks, {int? kursor}) => TextEditingValue(
      text: teks,
      selection: TextSelection.collapsed(offset: kursor ?? teks.length),
    );

void main() {
  const formatter = RibuanInputFormatter();

  String hasil(String input) =>
      formatter.formatEditUpdate(TextEditingValue.empty, _ketik(input)).text;

  group('RibuanInputFormatter - pemisah ribuan', () {
    test('contoh dari permintaan: 1.000, 1.000.000, 13.313, 29.283.134', () {
      expect(hasil('1000'), '1.000');
      expect(hasil('1000000'), '1.000.000');
      expect(hasil('13313'), '13.313');
      expect(hasil('29283134'), '29.283.134');
    });

    test('100000 dan 1938193 menjadi mudah dibaca', () {
      expect(hasil('100000'), '100.000');
      expect(hasil('1938193'), '1.938.193');
    });

    test('di bawah seribu tidak diberi titik', () {
      expect(hasil('7'), '7');
      expect(hasil('50'), '50');
      expect(hasil('999'), '999');
    });

    test('nol di depan dibuang: 01937719 -> 1.937.719', () {
      expect(hasil('01937719'), '1.937.719');
      expect(hasil('05'), '5');
    });

    test('hanya nol tetap satu "0"; kosong tetap kosong', () {
      expect(hasil('0'), '0');
      expect(hasil('000'), '0');
      expect(hasil(''), '');
    });

    test('karakter selain angka dibuang', () {
      expect(hasil('abc'), '');
      expect(hasil('1a2b3'), '123');
      expect(hasil('12,5'), '125');
      expect(hasil('-5000'), '5.000');
      expect(hasil('Rp 5000'), '5.000');
    });

    test('teks yang sudah berformat tidak berubah (idempoten)', () {
      expect(hasil('1.000.000'), '1.000.000');
      expect(hasil(hasil('29283134')), '29.283.134');
    });

    test('melebihi maxDigits ditolak dan nilai lama dipertahankan', () {
      const kecil = RibuanInputFormatter(maxDigits: 3);
      final lama = _ketik('123');
      final baru = kecil.formatEditUpdate(lama, _ketik('1234'));
      expect(baru, lama);
      expect(
        kecil.formatEditUpdate(TextEditingValue.empty, _ketik('999')).text,
        '999',
      );
    });

    test('hasil selalu dapat dibaca parseNominal()', () {
      expect(parseNominal(hasil('29283134')), 29283134);
      expect(parseNominal(hasil('01937719')), 1937719);
      expect(parseNominal(hasil('100000')), 100000);
    });
  });

  group('RibuanInputFormatter - posisi kursor', () {
    test('mengetik di akhir: kursor tetap di akhir', () {
      final v = formatter.formatEditUpdate(_ketik('100'), _ketik('1000'));
      expect(v.text, '1.000');
      expect(v.selection.baseOffset, 5);
    });

    test('mengetik di tengah: kursor mengikuti angka yang sama', () {
      // "1.000" lalu angka 5 disisipkan setelah angka pertama.
      final v = formatter.formatEditUpdate(
        _ketik('1.000'),
        _ketik('15.000', kursor: 2),
      );
      expect(v.text, '15.000');
      expect(v.selection.baseOffset, 2);
    });

    test('menghapus titik: tidak ada angka yang hilang', () {
      final v = formatter.formatEditUpdate(
        _ketik('1.000'),
        _ketik('1000', kursor: 1),
      );
      expect(v.text, '1.000');
      expect(v.selection.baseOffset, 1);
    });

    test('nol di depan dibuang dan kursor ikut bergeser', () {
      final v = formatter.formatEditUpdate(
        TextEditingValue.empty,
        _ketik('01', kursor: 2),
      );
      expect(v.text, '1');
      expect(v.selection.baseOffset, 1);
    });

    test('kolom dikosongkan: kursor di awal', () {
      final v = formatter.formatEditUpdate(_ketik('5'), _ketik(''));
      expect(v.text, '');
      expect(v.selection.baseOffset, 0);
    });
  });

  group('formatRibuan', () {
    test('memberi titik tiap tiga angka', () {
      expect(formatRibuan(0), '0');
      expect(formatRibuan(999), '999');
      expect(formatRibuan(1000), '1.000');
      expect(formatRibuan(1500000), '1.500.000');
      expect(formatRibuan(29283134), '29.283.134');
    });

    test('pecahan dipotong; negatif dan tak hingga menjadi 0', () {
      expect(formatRibuan(1234.99), '1.234');
      expect(formatRibuan(-500), '0');
      expect(formatRibuan(double.nan), '0');
      expect(formatRibuan(double.infinity), '0');
    });

    test('kebalikan dari parseNominal()', () {
      expect(parseNominal(formatRibuan(50000)), 50000);
      expect(parseNominal(formatRibuan(29283134)), 29283134);
    });
  });

  group('Kolom nominal pada TextField', () {
    testWidgets('mengetik 29283134 langsung tampil 29.283.134', (tester) async {
      final ctrl = TextEditingController();
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: TextField(
            controller: ctrl,
            keyboardType: TextInputType.number,
            inputFormatters: const [RibuanInputFormatter()],
          ),
        ),
      ));

      await tester.enterText(find.byType(TextField), '29283134');
      await tester.pump();
      expect(ctrl.text, '29.283.134');

      await tester.enterText(find.byType(TextField), '01937719');
      await tester.pump();
      expect(ctrl.text, '1.937.719');
    });
  });
}

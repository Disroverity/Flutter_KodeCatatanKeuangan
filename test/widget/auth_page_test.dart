import 'package:flutter/material.dart';
import 'package:flutter_kodecatatankeuangan/views/auth_page.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/server_palsu.dart';

Future<void> bukaAuthPage(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(420, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
  await tester.pumpWidget(const MaterialApp(home: AuthPage()));
}

/// Kolom teks berdasarkan label-nya (mis. 'Password').
TextField kolom(WidgetTester tester, String label) =>
    tester.widget<TextField>(find.widgetWithText(TextField, label));

void main() {
  setUp(resetApiClient);
  tearDown(resetApiClient);

  group('AuthPage - tampilan', () {
    testWidgets('membuka halaman login secara default', (tester) async {
      await bukaAuthPage(tester);
      expect(find.text('FinFlow'), findsOneWidget);
      expect(find.text('LOGIN'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Username'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Password'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Nama'), findsNothing);
    });

    testWidgets('berpindah ke form registrasi lalu kembali ke login', (tester) async {
      await bukaAuthPage(tester);

      await tester.tap(find.text('Register'));
      await tester.pump();
      expect(find.widgetWithText(TextField, 'Nama'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Konfirmasi Password'), findsOneWidget);
      expect(find.text('Daftar'), findsOneWidget);
      expect(find.text('LOGIN'), findsNothing);

      await tester.tap(find.text('Login'));
      await tester.pump();
      expect(find.text('LOGIN'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Nama'), findsNothing);
    });
  });

  group('AuthPage - tombol mata (lihat password)', () {
    testWidgets('password tersembunyi secara default; ketuk mata untuk menampilkan, ketuk lagi untuk menyembunyikan',
        (tester) async {
      await bukaAuthPage(tester);

      expect(kolom(tester, 'Password').obscureText, isTrue);
      expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();
      expect(kolom(tester, 'Password').obscureText, isFalse);
      expect(find.byIcon(Icons.visibility_off_outlined), findsOneWidget);

      await tester.tap(find.byIcon(Icons.visibility_off_outlined));
      await tester.pump();
      expect(kolom(tester, 'Password').obscureText, isTrue);
    });

    testWidgets('kolom username tidak ikut tersembunyi', (tester) async {
      await bukaAuthPage(tester);
      expect(kolom(tester, 'Username').obscureText, isFalse);
    });

    testWidgets('teks yang sudah diketik tidak hilang saat mata diketuk', (tester) async {
      await bukaAuthPage(tester);
      await tester.enterText(find.widgetWithText(TextField, 'Password'), 'rahasia123');

      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();

      expect(kolom(tester, 'Password').controller!.text, 'rahasia123');
    });

    testWidgets('tooltip berganti sesuai status', (tester) async {
      await bukaAuthPage(tester);
      expect(find.byTooltip('Tampilkan password'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.visibility_outlined));
      await tester.pump();
      expect(find.byTooltip('Sembunyikan password'), findsOneWidget);
    });

    testWidgets('keyboard tidak boleh menyimpan/menyarankan password (autocorrect & suggestions mati)',
        (tester) async {
      await bukaAuthPage(tester);
      final password = kolom(tester, 'Password');
      expect(password.autocorrect, isFalse);
      expect(password.enableSuggestions, isFalse);
    });

    testWidgets('form daftar: kolom password dan konfirmasi punya mata yang INDEPENDEN', (tester) async {
      await bukaAuthPage(tester);
      await tester.tap(find.text('Register'));
      await tester.pump();

      expect(find.byIcon(Icons.visibility_outlined), findsNWidgets(2));

      await tester.tap(find.byIcon(Icons.visibility_outlined).first);
      await tester.pump();

      expect(kolom(tester, 'Password').obscureText, isFalse);
      expect(kolom(tester, 'Konfirmasi Password').obscureText, isTrue);
    });
  });

  group('AuthPage - validasi & alur login', () {
    testWidgets('login dengan kolom kosong: muncul peringatan dan TIDAK ada request ke server', (tester) async {
      final server = ServerPalsu.balas({'success': true});
      await bukaAuthPage(tester);

      await tester.tap(find.text('LOGIN'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 750));

      expect(find.text('Data belum lengkap!'), findsOneWidget);
      expect(server.permintaan, isEmpty);
    });

    testWidgets('password salah: pesan server tampil dan tetap di halaman login', (tester) async {
      final server = ServerPalsu.balas(
        {'success': false, 'message': 'Username atau Password salah!'},
        status: 401,
      );
      await bukaAuthPage(tester);

      await tester.enterText(find.widgetWithText(TextField, 'Username'), 'budi');
      await tester.enterText(find.widgetWithText(TextField, 'Password'), 'salah');
      await tester.tap(find.text('LOGIN'));
      await tester.pumpAndSettle();

      expect(server.permintaan.length, 1);
      expect(find.text('Username atau Password salah!'), findsOneWidget);
      expect(find.byType(AuthPage), findsOneWidget);
      expect(find.text('LOGIN'), findsOneWidget); // tombol kembali aktif (loading selesai)
    });
  });
}

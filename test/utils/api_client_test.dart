import 'dart:async';
import 'dart:convert';

import 'package:flutter_kodecatatankeuangan/utils/api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import '../helpers/server_palsu.dart';

void main() {
  setUp(resetApiClient);
  tearDown(resetApiClient);

  group('request & header', () {
    test('GET: metode, path, dan hasil JSON', () async {
      final server = ServerPalsu.balas({'success': true, 'data': []});
      final hasil = await ApiClient.get('/transaksi');
      expect(server.terakhir.method, 'GET');
      expect(server.terakhir.url.path.endsWith('/transaksi'), isTrue);
      expect(hasil['success'], isTrue);
    });

    test('menyisipkan Authorization: Bearer <token> bila token ada', () async {
      ApiClient.token = 'tok123';
      final server = ServerPalsu.balas({'success': true});
      await ApiClient.get('/profil');
      expect(server.terakhir.headers['Authorization'], 'Bearer tok123');
    });

    test('tanpa token: tidak ada header Authorization', () async {
      final server = ServerPalsu.balas({'success': true});
      await ApiClient.get('/profil');
      expect(server.terakhir.headers.containsKey('Authorization'), isFalse);
    });

    test('auth:false (login/register) TIDAK mengirim token walau token tersimpan', () async {
      ApiClient.token = 'tok123';
      final server = ServerPalsu.balas({'success': true});
      await ApiClient.post('/login', body: {'username': 'a'}, auth: false);
      expect(server.terakhir.headers.containsKey('Authorization'), isFalse);
    });

    test('POST mengirim body JSON dengan Content-Type application/json', () async {
      final server = ServerPalsu.balas({'success': true});
      await ApiClient.post('/transaksi', body: {'nama_catatan': 'Kopi', 'jumlah': 15000});
      expect(server.terakhir.method, 'POST');
      expect(server.terakhir.headers['Content-Type'], contains('application/json'));
      expect(jsonDecode(server.terakhir.body), {'nama_catatan': 'Kopi', 'jumlah': 15000});
    });

    test('PUT dan DELETE memakai metode yang benar', () async {
      final server = ServerPalsu.balas({'success': true});
      await ApiClient.put('/preset/3', body: {'jumlah': 1});
      expect(server.terakhir.method, 'PUT');
      await ApiClient.delete('/preset/3');
      expect(server.terakhir.method, 'DELETE');
    });

    test('query string ditambahkan ke URL', () async {
      final server = ServerPalsu.balas({'success': true});
      await ApiClient.get('/laporan', query: {'startDate': '2026-01-01', 'endDate': '2026-01-31'});
      expect(server.terakhir.url.queryParameters, {'startDate': '2026-01-01', 'endDate': '2026-01-31'});
      await ApiClient.delete('/transaksi/5', query: {'jenis': 'Pemasukan'});
      expect(server.terakhir.url.queryParameters, {'jenis': 'Pemasukan'});
    });
  });

  group('penanganan respons & error (tidak pernah melempar exception)', () {
    test('respons bukan JSON (mis. halaman error proxy) -> pesan ramah', () async {
      ServerPalsu((_) async => http.Response('<html>Bad Gateway</html>', 502));
      final hasil = await ApiClient.get('/transaksi');
      expect(hasil['success'], isFalse);
      expect(hasil['message'], 'Respons server tidak valid (kode 502).');
    });

    test('JSON valid tetapi bukan objek (array) dianggap tidak valid', () async {
      ServerPalsu.balas([1, 2, 3]);
      final hasil = await ApiClient.get('/transaksi');
      expect(hasil['success'], isFalse);
      expect(hasil['message'], 'Respons server tidak valid (kode 200).');
    });

    test('body kosong dianggap tidak valid', () async {
      ServerPalsu((_) async => http.Response('', 200));
      final hasil = await ApiClient.get('/transaksi');
      expect(hasil['success'], isFalse);
    });

    test('server mati / jaringan putus -> pesan tidak dapat terhubung', () async {
      ServerPalsu((_) async => throw http.ClientException('Connection refused'));
      final hasil = await ApiClient.get('/transaksi');
      expect(hasil['success'], isFalse);
      expect(hasil['message'], 'Tidak dapat terhubung ke server.');
    });

    test('timeout -> pesan server tidak merespons', () async {
      ServerPalsu((_) async => throw TimeoutException('lambat'));
      final hasil = await ApiClient.get('/transaksi');
      expect(hasil['success'], isFalse);
      expect(hasil['message'], 'Server tidak merespons. Periksa koneksi lalu coba lagi.');
    });

    test('error 400/500 berisi JSON: pesan server diteruskan, TIDAK memicu logout', () async {
      var logout = 0;
      ApiClient.onUnauthorized = () async => logout++;
      ServerPalsu.balas({'success': false, 'message': 'Jumlah harus lebih dari 0!'}, status: 400);
      final hasil = await ApiClient.post('/transaksi', body: {});
      expect(hasil['message'], 'Jumlah harus lebih dari 0!');
      ServerPalsu.balas({'success': false, 'message': 'Terjadi kesalahan pada server.'}, status: 500);
      await ApiClient.get('/transaksi');
      expect(logout, 0);
    });
  });

  group('401 = sesi habis', () {
    test('memanggil onUnauthorized sekali dan tetap mengembalikan pesan server', () async {
      var logout = 0;
      ApiClient.token = 'kedaluwarsa';
      ApiClient.onUnauthorized = () async => logout++;
      ServerPalsu.balas({'success': false, 'message': 'Sesi telah berakhir.'}, status: 401);
      final hasil = await ApiClient.get('/transaksi');
      expect(logout, 1);
      expect(hasil['message'], 'Sesi telah berakhir.');
    });

    test('401 pada login (auth:false) = password salah, BUKAN sesi habis', () async {
      var logout = 0;
      ApiClient.onUnauthorized = () async => logout++;
      ServerPalsu.balas({'success': false, 'message': 'Username atau Password salah!'}, status: 401);
      final hasil = await ApiClient.post('/login', body: {}, auth: false);
      expect(logout, 0);
      expect(hasil['message'], 'Username atau Password salah!');
    });

    test('beberapa request gagal bersamaan -> logout hanya sekali', () async {
      var logout = 0;
      final selesai = Completer<void>();
      ApiClient.onUnauthorized = () async {
        logout++;
        await selesai.future; // logout "sedang berlangsung"
      };
      ServerPalsu.balas({'success': false, 'message': 'habis'}, status: 401);

      final semua = Future.wait([ApiClient.get('/a'), ApiClient.get('/b'), ApiClient.get('/c')]);
      await Future<void>.delayed(const Duration(milliseconds: 30));
      selesai.complete();
      await semua;
      expect(logout, 1);
    });

    test('setelah logout selesai, 401 berikutnya diproses lagi', () async {
      var logout = 0;
      ApiClient.onUnauthorized = () async => logout++;
      ServerPalsu.balas({'success': false}, status: 401);
      await ApiClient.get('/a');
      await ApiClient.get('/b');
      expect(logout, 2);
    });
  });
}

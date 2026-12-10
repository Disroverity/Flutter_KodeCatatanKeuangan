import 'package:flutter_kodecatatankeuangan/controllers/auth_controller.dart';
import 'package:flutter_kodecatatankeuangan/models/user.dart';
import 'package:flutter_kodecatatankeuangan/utils/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/server_palsu.dart';

void main() {
  late AuthController auth;

  setUp(() {
    resetApiClient();
    auth = AuthController();
  });
  tearDown(resetApiClient);

  group('register', () {
    test('konfirmasi password beda -> ditolak di klien, TANPA request ke server', () async {
      final server = ServerPalsu.balas({'success': true});
      final hasil = await auth.register('Budi', 'budi', 'rahasia1', 'rahasia2');
      expect(hasil['success'], isFalse);
      expect(hasil['message'], 'Konfirmasi password tidak sesuai!');
      expect(server.permintaan, isEmpty);
    });

    test('sukses: mengirim data ke /register tanpa token', () async {
      ApiClient.token = 'sisa-token';
      final server = ServerPalsu.balas({'success': true, 'message': 'Registrasi berhasil!'});
      final hasil = await auth.register('Budi', 'budi', 'rahasia1', 'rahasia1');
      expect(hasil['success'], isTrue);
      expect(hasil['message'], 'Registrasi berhasil!');
      expect(server.terakhir.method, 'POST');
      expect(server.terakhir.url.path.endsWith('/register'), isTrue);
      expect(server.terakhir.headers.containsKey('Authorization'), isFalse);
      expect(server.bodyTerakhir, {'nama_lengkap': 'Budi', 'username': 'budi', 'password': 'rahasia1'});
    });

    test('gagal: pesan dari server diteruskan', () async {
      ServerPalsu.balas({'success': false, 'message': 'Username sudah terdaftar!'}, status: 400);
      final hasil = await auth.register('Budi', 'budi', 'rahasia1', 'rahasia1');
      expect(hasil['success'], isFalse);
      expect(hasil['message'], 'Username sudah terdaftar!');
    });
  });

  group('login', () {
    final respons = {
      'success': true,
      'message': 'Login berhasil!',
      'token': 'jwt.token.xyz',
      'user': {'user_id': 'USR-1', 'nama_lengkap': 'Budi', 'username': 'budi', 'email': 'b@mail.com'},
    };

    test('sukses: mengembalikan User dan token', () async {
      final server = ServerPalsu.balas(respons);
      final hasil = await auth.login('budi', 'rahasia1');
      expect(hasil['success'], isTrue);
      expect(hasil['user'], isA<User>());
      expect((hasil['user'] as User).userId, 'USR-1');
      expect(hasil['token'], 'jwt.token.xyz');
      expect(server.bodyTerakhir, {'username': 'budi', 'password': 'rahasia1'});
      expect(server.terakhir.headers.containsKey('Authorization'), isFalse);
    });

    test('password salah: gagal, pesan server dipakai, dan TIDAK memicu logout otomatis', () async {
      var logout = 0;
      ApiClient.onUnauthorized = () async => logout++;
      ServerPalsu.balas({'success': false, 'message': 'Username atau Password salah!'}, status: 401);
      final hasil = await auth.login('budi', 'salah');
      expect(hasil['success'], isFalse);
      expect(hasil['message'], 'Username atau Password salah!');
      expect(logout, 0);
    });

    test('respons "sukses" tanpa token dianggap GAGAL (tidak membuat sesi setengah jadi)', () async {
      ServerPalsu.balas({'success': true, 'message': 'ok', 'user': respons['user']});
      final hasil = await auth.login('budi', 'rahasia1');
      expect(hasil['success'], isFalse);
      expect(hasil.containsKey('user'), isFalse);
    });

    test('server tidak terjangkau -> gagal dengan pesan, bukan exception', () async {
      ServerPalsu((_) async => throw Exception('socket'));
      final hasil = await auth.login('budi', 'rahasia1');
      expect(hasil['success'], isFalse);
      expect(hasil['message'], 'Tidak dapat terhubung ke server.');
    });
  });
}

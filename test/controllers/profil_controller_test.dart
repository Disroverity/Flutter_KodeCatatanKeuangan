import 'package:flutter_kodecatatankeuangan/controllers/profil_controller.dart';
import 'package:flutter_kodecatatankeuangan/utils/api_client.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/server_palsu.dart';

void main() {
  late ProfilController profil;

  setUp(() {
    resetApiClient();
    profil = ProfilController();
  });
  tearDown(resetApiClient);

  group('validateProfileData', () {
    String? cek({String nama = 'Budi', String email = 'budi@mail.com', String telp = ''}) =>
        profil.validateProfileData(namaLengkap: nama, email: email, noTelp: telp);

    test('data valid -> null', () {
      expect(cek(), isNull);
      expect(cek(telp: '0812-3456 7890'), isNull);
      expect(cek(telp: '+62 812 3456'), isNull);
    });

    test('nama atau email kosong', () {
      expect(cek(nama: '  '), 'Data profil tidak boleh kosong');
      expect(cek(email: ''), 'Data profil tidak boleh kosong');
    });

    test('format email tidak valid', () {
      for (final salah in ['budi', 'budi@', '@mail.com', 'budi@mail', 'bu di@mail.com']) {
        expect(cek(email: salah), 'Format email tidak valid', reason: salah);
      }
    });

    test('format nomor telepon tidak valid', () {
      expect(cek(telp: 'abc12345'), 'Format nomor telepon tidak valid');
      expect(cek(telp: '123'), 'Format nomor telepon tidak valid'); // terlalu pendek
      expect(cek(telp: '1' * 21), 'Format nomor telepon tidak valid'); // terlalu panjang
    });
  });

  group('validatePasswordInput', () {
    String? cek(String lama, String baru, String konf) =>
        profil.validatePasswordInput(passLama: lama, passBaru: baru, confirmPassBaru: konf);

    test('valid -> null', () => expect(cek('lama1', 'baru1', 'baru1'), isNull));

    test('ada kolom kosong', () {
      expect(cek('', 'baru1', 'baru1'), 'Data password tidak boleh kosong');
      expect(cek('lama1', '', ''), 'Data password tidak boleh kosong');
    });

    test('konfirmasi tidak sama atau kurang dari 4 karakter', () {
      const pesan = 'Password baru minimal 4 karakter dan harus sama dengan konfirmasi';
      expect(cek('lama1', 'baru1', 'beda'), pesan);
      expect(cek('lama1', 'abc', 'abc'), pesan);
      expect(cek('lama1', 'abcd', 'abcd'), isNull); // batas bawah tepat 4
    });
  });

  group('permintaan ke server', () {
    test('updateProfile: PUT /profil, nilai di-trim, userId TIDAK dikirim', () async {
      final server = ServerPalsu.balas({'success': true});
      await profil.updateProfile(
          userId: 'USR-1', namaLengkap: '  Budi  ', email: ' b@mail.com ', noTelp: ' 0812 ', fotoProfil: 'avatar_2');
      expect(server.terakhir.method, 'PUT');
      expect(server.terakhir.url.path.endsWith('/profil'), isTrue);
      expect(server.bodyTerakhir, {
        'nama_lengkap': 'Budi', 'email': 'b@mail.com', 'no_telp': '0812', 'foto_profil': 'avatar_2',
      });
    });

    test('changePassword: PUT /profil/password dengan kunci sesuai kontrak backend', () async {
      final server = ServerPalsu.balas({'success': true});
      await profil.changePassword(userId: 'USR-1', passLama: 'lama', passBaru: 'baru', confirmPassBaru: 'baru');
      expect(server.terakhir.url.path.endsWith('/profil/password'), isTrue);
      expect(server.bodyTerakhir, {'password_lama': 'lama', 'password_baru': 'baru', 'konfirmasi_password': 'baru'});
    });

    test('password lama salah (400) tidak memicu logout otomatis', () async {
      var logout = 0;
      ApiClient.onUnauthorized = () async => logout++;
      ServerPalsu.balas({'success': false, 'message': 'Password lama salah'}, status: 400);
      final hasil = await profil.changePassword(userId: 'U', passLama: 'x', passBaru: 'yyyy', confirmPassBaru: 'yyyy');
      expect(hasil['message'], 'Password lama salah');
      expect(logout, 0);
    });

    test('updateNotifikasi: PUT /profil/notifikasi', () async {
      final server = ServerPalsu.balas({'success': true});
      await profil.updateNotifikasi('USR-1', false);
      expect(server.terakhir.url.path.endsWith('/profil/notifikasi'), isTrue);
      expect(server.bodyTerakhir, {'notif_aktif': false});
    });

    test('catatAktivitas: POST /logs tanpa user_id (server memakai token)', () async {
      final server = ServerPalsu.balas({'success': true});
      await ProfilController.catatAktivitas(userId: 'abaikan', modul: 'Uji', aksi: 'Aksi', detail: 'rincian');
      expect(server.terakhir.url.path.endsWith('/logs'), isTrue);
      expect(server.bodyTerakhir, {'modul': 'Uji', 'aksi': 'Aksi', 'detail': 'rincian'});
    });

    test('getActivityLogs: daftar bila sukses, [] bila gagal', () async {
      ServerPalsu.balas({'success': true, 'logs': [{'aksi': 'Login'}, {'aksi': 'Logout'}]});
      expect((await profil.getActivityLogs('U')).length, 2);
      ServerPalsu.balas({'success': false});
      expect(await profil.getActivityLogs('U'), isEmpty);
    });
  });
}

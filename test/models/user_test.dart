import 'package:flutter_kodecatatankeuangan/models/user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('User.fromJson', () {
    test('memetakan semua field dari respons login', () {
      final u = User.fromJson({
        'user_id': 'USR-1',
        'nama_lengkap': 'Budi',
        'username': 'budi',
        'email': 'budi@mail.com',
        'no_telp': '0812',
        'foto_profil': 'avatar_3',
      });
      expect(u.userId, 'USR-1');
      expect(u.namaLengkap, 'Budi');
      expect(u.username, 'budi');
      expect(u.email, 'budi@mail.com');
      expect(u.nomorTelepon, '0812');
      expect(u.fotoProfil, 'avatar_3');
    });

    test('nomor telepon: kunci no_telp maupun nomor_telepon sama-sama dibaca', () {
      expect(User.fromJson({'no_telp': '111'}).nomorTelepon, '111');
      expect(User.fromJson({'nomor_telepon': '222'}).nomorTelepon, '222');
    });

    test('id boleh datang dari kunci id atau userId', () {
      expect(User.fromJson({'id': 7}).userId, '7');
      expect(User.fromJson({'userId': 'X'}).userId, 'X');
    });

    test('field hilang -> string kosong / null, tidak crash', () {
      final u = User.fromJson({});
      expect(u.namaLengkap, '');
      expect(u.username, '');
      expect(u.email, '');
      expect(u.userId, isNull);
      expect(u.nomorTelepon, isNull);
      expect(u.fotoProfil, isNull);
    });
  });

  group('User.toJson & copyWith', () {
    test('toJson lalu fromJson menghasilkan data yang sama (round trip sesi)', () {
      final asli = User(
        userId: 'USR-9',
        namaLengkap: 'Sari',
        username: 'sari',
        email: 's@mail.com',
        nomorTelepon: '0899',
        fotoProfil: 'avatar_1',
      );
      final salinan = User.fromJson(asli.toJson());
      expect(salinan.toJson(), asli.toJson());
      expect(asli.toJson()['no_telp'], '0899');
    });

    test('copyWith hanya mengubah field yang diberikan', () {
      final u = User(userId: 'U', namaLengkap: 'A', username: 'a', email: 'a@a.a');
      final v = u.copyWith(namaLengkap: 'B');
      expect(v.namaLengkap, 'B');
      expect(v.username, 'a');
      expect(v.userId, 'U');
    });
  });
}

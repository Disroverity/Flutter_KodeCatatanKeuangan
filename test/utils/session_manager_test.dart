import 'dart:convert';

import 'package:flutter_kodecatatankeuangan/models/user.dart';
import 'package:flutter_kodecatatankeuangan/utils/api_client.dart';
import 'package:flutter_kodecatatankeuangan/utils/session_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/server_palsu.dart';

// Kunci penyimpanan (dikunci di tes agar perubahan tak sengaja langsung ketahuan).
const _kUser = 'finflow_user_json';
const _kWaktu = 'finflow_login_time_ms';
const _kToken = 'finflow_token';

User _contohUser() => User(
      userId: 'USR-ABC123',
      namaLengkap: 'Budi Santoso',
      username: 'budi',
      email: 'budi@mail.com',
      nomorTelepon: '0812345',
      fotoProfil: 'avatar_2',
    );

int _hariLalu(int hari) =>
    DateTime.now().subtract(Duration(days: hari)).millisecondsSinceEpoch;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    resetApiClient();
  });
  tearDown(resetApiClient);

  test('simpan lalu pulihkan: user sama dan token dipasang kembali ke ApiClient', () async {
    await SessionManager.saveLoginSession(_contohUser(), 'tok-abc');
    expect(ApiClient.token, 'tok-abc');

    ApiClient.token = null; // simulasi aplikasi dibuka ulang
    final user = await SessionManager.getActiveUserIfValid();
    expect(user, isNotNull);
    expect(user!.userId, 'USR-ABC123');
    expect(user.namaLengkap, 'Budi Santoso');
    expect(user.nomorTelepon, '0812345');
    expect(ApiClient.token, 'tok-abc');
  });

  test('belum pernah login -> null dan token tetap kosong', () async {
    expect(await SessionManager.getActiveUserIfValid(), isNull);
    expect(ApiClient.token, isNull);
  });

  test('sesi lama TANPA token (dari versi sebelum JWT) ditolak dan dibersihkan', () async {
    SharedPreferences.setMockInitialValues({
      _kUser: jsonEncode(_contohUser().toJson()),
      _kWaktu: DateTime.now().millisecondsSinceEpoch,
    });
    expect(await SessionManager.getActiveUserIfValid(), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(_kUser), isNull);
  });

  test('sesi 6 hari masih berlaku', () async {
    SharedPreferences.setMockInitialValues({
      _kUser: jsonEncode(_contohUser().toJson()),
      _kToken: 'tok',
      _kWaktu: _hariLalu(6),
    });
    expect(await SessionManager.getActiveUserIfValid(), isNotNull);
  });

  test('sesi 8 hari (lewat batas 7 hari) kedaluwarsa dan dibersihkan', () async {
    SharedPreferences.setMockInitialValues({
      _kUser: jsonEncode(_contohUser().toJson()),
      _kToken: 'tok',
      _kWaktu: _hariLalu(8),
    });
    expect(await SessionManager.getActiveUserIfValid(), isNull);
    expect(ApiClient.token, isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(_kToken), isNull);
    expect(prefs.getInt(_kWaktu), isNull);
  });

  test('data sesi rusak (bukan JSON) tidak membuat crash: dianggap tidak login', () async {
    SharedPreferences.setMockInitialValues({
      _kUser: '{bukan json',
      _kToken: 'tok',
      _kWaktu: DateTime.now().millisecondsSinceEpoch,
    });
    expect(await SessionManager.getActiveUserIfValid(), isNull);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(_kUser), isNull);
  });

  test('updateNamaLengkap mengubah nama pada sesi tersimpan', () async {
    await SessionManager.saveLoginSession(_contohUser(), 'tok');
    await SessionManager.updateNamaLengkap('Budi Baru');
    final user = await SessionManager.getActiveUserIfValid();
    expect(user!.namaLengkap, 'Budi Baru');
    expect(user.username, 'budi');
  });

  test('updateNamaLengkap tanpa sesi tidak error', () async {
    await SessionManager.updateNamaLengkap('Siapa pun');
    expect(await SessionManager.getActiveUserIfValid(), isNull);
  });

  test('clearSession menghapus semuanya termasuk token di ApiClient', () async {
    await SessionManager.saveLoginSession(_contohUser(), 'tok');
    await SessionManager.clearSession();
    expect(ApiClient.token, isNull);
    expect(await SessionManager.getActiveUserIfValid(), isNull);
  });
}

// Server palsu untuk pengujian: mencatat semua request yang dikirim aplikasi dan membalas
// dengan JSON yang kita tentukan. Tidak ada koneksi jaringan sungguhan.
import 'dart:convert';

import 'package:flutter_kodecatatankeuangan/utils/api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// Membuat respons JSON (charset UTF-8 agar aman untuk huruf non-ASCII).
http.Response balasanJson(Object? isi, [int status = 200]) => http.Response(
      jsonEncode(isi),
      status,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );

class ServerPalsu {
  /// Semua request yang diterima, berurutan.
  final List<http.Request> permintaan = [];

  /// [pengendali] menentukan balasan untuk setiap request.
  ServerPalsu(Future<http.Response> Function(http.Request) pengendali) {
    ApiClient.client = MockClient((req) async {
      permintaan.add(req);
      return pengendali(req);
    });
  }

  /// Server yang selalu membalas JSON yang sama.
  factory ServerPalsu.balas(Object? isi, {int status = 200}) =>
      ServerPalsu((_) async => balasanJson(isi, status));

  http.Request get terakhir => permintaan.last;

  /// Isi body request terakhir (JSON) sebagai Map.
  Map<String, dynamic> get bodyTerakhir => jsonDecode(terakhir.body) as Map<String, dynamic>;
}

/// Mengembalikan state global ApiClient ke kondisi awal. Panggil di setUp dan tearDown.
void resetApiClient() {
  ApiClient.token = null;
  ApiClient.onUnauthorized = null;
}

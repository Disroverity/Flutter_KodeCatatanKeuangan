// Smoke test: aplikasi dapat dibuka dan memilih layar awal yang benar berdasarkan sesi tersimpan.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_kodecatatankeuangan/main.dart';
import 'package:flutter_kodecatatankeuangan/utils/api_client.dart';
import 'package:flutter_kodecatatankeuangan/views/auth_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _userJson = jsonEncode({
  'user_id': 'USR-1',
  'nama_lengkap': 'Budi',
  'username': 'budi',
  'email': 'budi@mail.com',
});

void main() {
  setUp(() => ApiClient.token = null);
  tearDown(() => ApiClient.token = null);

  testWidgets('tanpa sesi: sempat memeriksa sesi lalu menampilkan halaman login', (tester) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(const FinFlowApp());
    expect(find.byType(CircularProgressIndicator), findsOneWidget); // sedang memeriksa sesi

    await tester.pumpAndSettle();
    expect(find.byType(AuthPage), findsOneWidget);
    expect(find.text('FinFlow'), findsOneWidget);
    expect(find.text('LOGIN'), findsOneWidget);
  });

  testWidgets('sesi lama tanpa token (sebelum JWT): login ulang dan sesi usang dibersihkan', (tester) async {
    SharedPreferences.setMockInitialValues({
      'finflow_user_json': _userJson,
      'finflow_login_time_ms': DateTime.now().millisecondsSinceEpoch,
    });

    await tester.pumpWidget(const FinFlowApp());
    await tester.pumpAndSettle();

    expect(find.byType(AuthPage), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('finflow_user_json'), isNull);
  });

  testWidgets('sesi kedaluwarsa (8 hari): kembali ke halaman login', (tester) async {
    SharedPreferences.setMockInitialValues({
      'finflow_user_json': _userJson,
      'finflow_token': 'token-lama',
      'finflow_login_time_ms': DateTime.now().subtract(const Duration(days: 8)).millisecondsSinceEpoch,
    });

    await tester.pumpWidget(const FinFlowApp());
    await tester.pumpAndSettle();

    expect(find.byType(AuthPage), findsOneWidget);
    expect(ApiClient.token, isNull);
  });
}

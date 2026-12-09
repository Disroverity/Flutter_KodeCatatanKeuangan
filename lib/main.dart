import 'package:flutter/material.dart';
import 'models/user.dart';
import 'utils/api_client.dart';
import 'utils/session_manager.dart';
import 'views/auth_page.dart';
import 'views/home_page.dart';

/// Kunci navigator global: dipakai untuk berpindah ke halaman login dari luar widget
/// (mis. saat token ditolak server).
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

/// Titik masuk utama aplikasi FinFlow.
void main() {
  // Token habis / tidak valid -> bersihkan sesi lalu kembali ke halaman login.
  ApiClient.onUnauthorized = () async {
    await SessionManager.clearSession();
    navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const AuthPage()),
      (_) => false,
    );
  };
  runApp(const FinFlowApp());
}

// Widget akar aplikasi FinFlow yang mengatur tema dan halaman awal.
class FinFlowApp extends StatelessWidget {
  /// Membuat instance [FinFlowApp].
  const FinFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'FinFlow - Catatan Keuangan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const SessionGate(),
    );
  }
}

/// Menentukan layar awal berdasarkan status dan masa berlaku sesi login.
class SessionGate extends StatelessWidget {
  const SessionGate({super.key});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<User?>(
      future: SessionManager.getActiveUserIfValid(),
      builder: (context, snapshot) {
        // Tampilkan indikator saat memeriksa sesi tersimpan dari penyimpanan lokal.
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final User? activeUser = snapshot.data;
        if (activeUser != null) {
          return HomePage(user: activeUser);
        }

        // Arahkan ke halaman autentikasi jika belum login atau sesi sudah kadaluarsa.
        return const AuthPage();
      },
    );
  }
}

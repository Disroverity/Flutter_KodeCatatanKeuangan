import 'package:flutter/material.dart';
import 'models/user.dart';
import 'utils/session_manager.dart';
import 'views/auth_page.dart';
import 'views/home_page.dart';

/// Titik masuk utama aplikasi FinFlow.
void main() {
  runApp(const FinFlowApp());
}

// Widget akar aplikasi FinFlow yang mengatur tema dan halaman awal.
class FinFlowApp extends StatelessWidget {
  /// Membuat instance [FinFlowApp].
  const FinFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FinFlow - Catatan Keuangan',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: const _SessionGate(),
    );
  }
}

/// Menentukan layar awal berdasarkan status dan masa berlaku sesi login.
class _SessionGate extends StatelessWidget {
  const _SessionGate();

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
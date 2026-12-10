import 'package:flutter/material.dart';
import '../controllers/auth_controller.dart';
import 'home_page.dart';
import '../models/user.dart';
import '../utils/session_manager.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key});

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  bool _isLoginTab = true; 
  final AuthController _authController = AuthController();
  bool _isLoading = false;
  bool _sembunyikanPasswordLogin = true;
  bool _sembunyikanPasswordDaftar = true;
  bool _sembunyikanKonfirmasiDaftar = true;

  final TextEditingController _loginUsernameController = TextEditingController();
  final TextEditingController _loginPasswordController = TextEditingController();

  final TextEditingController _regNamaController = TextEditingController();
  final TextEditingController _regUsernameController = TextEditingController();
  final TextEditingController _regPasswordController = TextEditingController();
  final TextEditingController _regConfPasswordController = TextEditingController();

  void _handleLogin() async {
    String username = _loginUsernameController.text.trim();
    String password = _loginPasswordController.text.trim();

    if (username.isEmpty || password.isEmpty) {
      _showSnackBar('Data belum lengkap!');
      return;
    }

    setState(() => _isLoading = true);
    final res = await _authController.login(username, password);

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (res['success']) {
      final User loggedInUser = res['user'];
      try {
        await SessionManager.saveLoginSession(loggedInUser, res['token'] as String);
      } catch (e) {
        debugPrint('Session error: $e');
      }

      if (!mounted) return;
      _showSnackBar('Login Berhasil! Selamat datang ${loggedInUser.namaLengkap}');

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => HomePage(user: loggedInUser),
        ),
      );
    } else {
      _showSnackBar(res['message'] ?? 'Login gagal!');
    }
  }

  void _handleRegister() async {
    String nama = _regNamaController.text.trim();
    String username = _regUsernameController.text.trim();
    String password = _regPasswordController.text.trim();
    String confPassword = _regConfPasswordController.text.trim();

    if (nama.isEmpty || username.isEmpty || password.isEmpty || confPassword.isEmpty) {
      _showSnackBar('Data belum lengkap!');
      return;
    }

    setState(() => _isLoading = true);
    final res = await _authController.register(nama, username, password, confPassword);
    setState(() => _isLoading = false);

    _showSnackBar(res['message']);
    if (res['success']) {
      setState(() => _isLoginTab = true);
    }
  }

  void _showSnackBar(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  void dispose() {
    _loginUsernameController.dispose();
    _loginPasswordController.dispose();
    _regNamaController.dispose();
    _regUsernameController.dispose();
    _regPasswordController.dispose();
    _regConfPasswordController.dispose();
    super.dispose();
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 20),

                // 1. Judul Utama Aplikasi (Paling Atas) - "FinFlow"
                Text(
                  'FinFlow',
                  style: const TextStyle(
                    fontSize: 32, 
                    fontWeight: FontWeight.bold,
                    color: Colors.black,
                  ),
                ),

                const SizedBox(height: 20),

                // 2. Navigasi Tab (Login / Register) di Bawahnya
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: () => setState(() => _isLoginTab = true),
                      child: Text(
                        'Login',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: _isLoginTab ? FontWeight.bold : FontWeight.normal,
                          color: _isLoginTab ? Colors.deepPurple : Colors.grey,
                        ),
                      ),
                    ),
                    const SizedBox(width: 30),
                    GestureDetector(
                      onTap: () => setState(() => _isLoginTab = false),
                      child: Text(
                        'Register',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: !_isLoginTab ? FontWeight.bold : FontWeight.normal,
                          color: !_isLoginTab ? Colors.deepPurple : Colors.grey,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 20),
                _isLoginTab ? _buildLoginForm() : _buildRegisterForm(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Kolom password dengan tombol mata untuk menampilkan / menyembunyikan teks yang diketik.
  Widget _kolomPassword({
    required TextEditingController controller,
    required String label,
    required bool tersembunyi,
    required VoidCallback onToggle,
    IconData? ikonAwal,
  }) {
    return TextField(
      controller: controller,
      obscureText: tersembunyi,
      autocorrect: false,
      enableSuggestions: false,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: ikonAwal == null ? null : Icon(ikonAwal),
        suffixIcon: IconButton(
          tooltip: tersembunyi ? 'Tampilkan password' : 'Sembunyikan password',
          icon: Icon(tersembunyi ? Icons.visibility_outlined : Icons.visibility_off_outlined),
          onPressed: onToggle,
        ),
      ),
    );
  }

  Widget _buildLoginForm() {
    return Column(
      children: [
        TextField(
          controller: _loginUsernameController,
          decoration: const InputDecoration(labelText: 'Username', prefixIcon: Icon(Icons.person_outline)),
        ),
        const SizedBox(height: 12),
        _kolomPassword(
          controller: _loginPasswordController,
          label: 'Password',
          ikonAwal: Icons.lock_outline,
          tersembunyi: _sembunyikanPasswordLogin,
          onToggle: () => setState(() => _sembunyikanPasswordLogin = !_sembunyikanPasswordLogin),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _handleLogin,
            child: _isLoading ? const CircularProgressIndicator() : const Text('LOGIN'),
          ),
        ),
        TextButton(
          onPressed: () => setState(() => _isLoginTab = false),
          child: const Text('Belum Punya akun? Daftar'),
        ),
      ],
    );
  }

  Widget _buildRegisterForm() {
    return Column(
      children: [
        TextField(
          controller: _regNamaController,
          decoration: const InputDecoration(labelText: 'Nama'),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _regUsernameController,
          decoration: const InputDecoration(labelText: 'Username'),
        ),
        const SizedBox(height: 12),
        _kolomPassword(
          controller: _regPasswordController,
          label: 'Password',
          tersembunyi: _sembunyikanPasswordDaftar,
          onToggle: () => setState(() => _sembunyikanPasswordDaftar = !_sembunyikanPasswordDaftar),
        ),
        const SizedBox(height: 12),
        _kolomPassword(
          controller: _regConfPasswordController,
          label: 'Konfirmasi Password',
          tersembunyi: _sembunyikanKonfirmasiDaftar,
          onToggle: () => setState(() => _sembunyikanKonfirmasiDaftar = !_sembunyikanKonfirmasiDaftar),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _handleRegister,
            child: _isLoading ? const CircularProgressIndicator() : const Text('Daftar'),
          ),
        ),
        TextButton(
          onPressed: () => setState(() => _isLoginTab = true),
          child: const Text('Sudah memiliki akun? Masuk'),
        ),
      ],
    );
  }
}
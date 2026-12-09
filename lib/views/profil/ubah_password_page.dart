import 'package:flutter/material.dart';

import '../../controllers/profil_controller.dart';
import '../../config/app_colors.dart';

// =========================================================================
// HALAMAN UBAH PASSWORD
// =========================================================================
class UbahPasswordPage extends StatefulWidget {
  final String userId;
  final ProfilController controller;

  const UbahPasswordPage({
    super.key,
    required this.userId,
    required this.controller,
  });

  @override
  State<UbahPasswordPage> createState() => _UbahPasswordPageState();
}

class _UbahPasswordPageState extends State<UbahPasswordPage> {
  final TextEditingController _lamaCtrl = TextEditingController();
  final TextEditingController _baruCtrl = TextEditingController();
  final TextEditingController _konfirmasiCtrl = TextEditingController();

  bool _obscureLama = true;
  bool _obscureBaru = true;
  bool _obscureKonfirmasi = true;
  bool _isSaving = false;

  Future<void> _simpanPassword() async {
    final err = widget.controller.validatePasswordInput(
      passLama: _lamaCtrl.text,
      passBaru: _baruCtrl.text,
      confirmPassBaru: _konfirmasiCtrl.text,
    );

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.expenseRed),
      );
      return;
    }

    setState(() => _isSaving = true);
    final res = await widget.controller.changePassword(
      userId: widget.userId,
      passLama: _lamaCtrl.text,
      passBaru: _baruCtrl.text,
      confirmPassBaru: _konfirmasiCtrl.text,
    );
    setState(() => _isSaving = false);

    if (mounted) {
      if (res['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message'] ?? 'Password berhasil diubah!'),
            backgroundColor: AppColors.babyBluePrimary,
          ),
        );
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message'] ?? 'Password lama salah'),
            backgroundColor: AppColors.expenseRed,
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    _lamaCtrl.dispose();
    _baruCtrl.dispose();
    _konfirmasiCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        backgroundColor: AppColors.creamBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Ubah Password',
          style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 19),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Password Lama
            const Text('Password Lama',
                style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 14)),
            const SizedBox(height: 6),
            TextField(
              controller: _lamaCtrl,
              obscureText: _obscureLama,
              decoration: _passDecoration(
                hint: 'Masukkan password lama',
                obscure: _obscureLama,
                onToggle: () => setState(() => _obscureLama = !_obscureLama),
              ),
            ),
            const SizedBox(height: 16),

            // Password Baru
            const Text('Password Baru',
                style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 14)),
            const SizedBox(height: 6),
            TextField(
              controller: _baruCtrl,
              obscureText: _obscureBaru,
              decoration: _passDecoration(
                hint: 'Masukkan password baru',
                obscure: _obscureBaru,
                onToggle: () => setState(() => _obscureBaru = !_obscureBaru),
              ),
            ),
            const SizedBox(height: 16),

            // Konfirmasi Password Baru
            const Text('Konfirmasi Password Baru',
                style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 14)),
            const SizedBox(height: 6),
            TextField(
              controller: _konfirmasiCtrl,
              obscureText: _obscureKonfirmasi,
              decoration: _passDecoration(
                hint: 'Konfirmasi password baru',
                obscure: _obscureKonfirmasi,
                onToggle: () => setState(() => _obscureKonfirmasi = !_obscureKonfirmasi),
              ),
            ),
            const SizedBox(height: 28),

            // Batal & Simpan
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.creamCard,
                      foregroundColor: AppColors.textDark,
                      side: BorderSide.none,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Batal', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _simpanPassword,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.babyBluePrimary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                          )
                        : const Text('Simpan', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _passDecoration({
    required String hint,
    required bool obscure,
    required VoidCallback onToggle,
  }) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
      // Ikon mata
      suffixIcon: IconButton(
        icon: Icon(
          obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
          color: AppColors.textMuted,
        ),
        onPressed: onToggle,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.babyBlueSoft),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.babyBluePrimary, width: 1.5),
      ),
    );
  }
}

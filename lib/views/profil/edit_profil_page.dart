import 'package:flutter/material.dart';

import '../../controllers/profil_controller.dart';
import '../../config/app_colors.dart';
import 'avatar_widget.dart';

// =========================================================================
// HALAMAN EDIT PROFIL
// =========================================================================
class EditProfilPage extends StatefulWidget {
  final String userId;
  final ProfilController controller;
  final String initialNama;
  final String initialEmail;
  final String initialNoTelp;
  final String initialFoto;

  const EditProfilPage({
    super.key,
    required this.userId,
    required this.controller,
    required this.initialNama,
    required this.initialEmail,
    required this.initialNoTelp,
    required this.initialFoto,
  });

  @override
  State<EditProfilPage> createState() => _EditProfilPageState();
}

class _EditProfilPageState extends State<EditProfilPage> {
  late TextEditingController _namaController;
  late TextEditingController _emailController;
  late TextEditingController _telpController;
  late String _selectedAvatar;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _namaController = TextEditingController(text: widget.initialNama);
    _emailController = TextEditingController(text: widget.initialEmail);
    _telpController = TextEditingController(text: widget.initialNoTelp);
    _selectedAvatar = widget.initialFoto;
  }

  @override
  void dispose() {
    _namaController.dispose();
    _emailController.dispose();
    _telpController.dispose();
    super.dispose();
  }

  // Ubah Foto (Memilih Avatar Profil)
  void _pilihAvatar() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.creamBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Pilih Foto Profil',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: AppColors.textDark),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: ['avatar_1', 'avatar_2', 'avatar_3', 'avatar_4'].map((key) {
                final isSelected = _selectedAvatar == key;
                return GestureDetector(
                  onTap: () {
                    setState(() => _selectedAvatar = key);
                    Navigator.pop(ctx);
                  },
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? AppColors.babyBluePrimary : Colors.transparent,
                        width: 3,
                      ),
                    ),
                    child: buildAvatarWidget(key, radius: 30),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Future<void> _simpanProfil() async {
    final err = widget.controller.validateProfileData(
      namaLengkap: _namaController.text,
      email: _emailController.text,
      noTelp: _telpController.text,
    );

    if (err != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.expenseRed),
      );
      return;
    }

    setState(() => _isSaving = true);
    final res = await widget.controller.updateProfile(
      userId: widget.userId,
      namaLengkap: _namaController.text,
      email: _emailController.text,
      noTelp: _telpController.text,
      fotoProfil: _selectedAvatar,
    );
    setState(() => _isSaving = false);

    if (mounted) {
      if (res['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message'] ?? 'Profil berhasil diperbarui!'),
            backgroundColor: AppColors.babyBluePrimary,
          ),
        );
        Navigator.pop(context, true);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message'] ?? 'Gagal memperbarui profil'),
            backgroundColor: AppColors.expenseRed,
          ),
        );
      }
    }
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
          'Edit Profile',
          style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 19),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Profil & Tombol Ubah Foto
            Center(
              child: Column(
                children: [
                  buildAvatarWidget(_selectedAvatar, radius: 44),
                  const SizedBox(height: 12),
                  OutlinedButton(
                    onPressed: _pilihAvatar,
                    style: OutlinedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.textDark,
                      side: const BorderSide(color: AppColors.babyBlueSoft),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text('Ubah Foto', style: TextStyle(fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Nama Lengkap
            _buildInputLabel('Nama Lengkap'),
            TextField(
              controller: _namaController,
              decoration: _inputDecoration('Masukkan nama lengkap'),
            ),
            const SizedBox(height: 16),

            // Email
            _buildInputLabel('Email'),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: _inputDecoration('Masukkan email'),
            ),
            const SizedBox(height: 16),

            // Nomor Telepon
            _buildInputLabel('Nomor Telepon'),
            TextField(
              controller: _telpController,
              keyboardType: TextInputType.phone,
              decoration: _inputDecoration('Masukkan nomor telepon'),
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
                    onPressed: _isSaving ? null : _simpanProfil,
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

  Widget _buildInputLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 14),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: Colors.white,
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

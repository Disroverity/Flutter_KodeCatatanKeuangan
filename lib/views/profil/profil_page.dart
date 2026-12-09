import 'package:flutter/material.dart';

import '../../controllers/profil_controller.dart';
import '../../utils/session_manager.dart';
import '../auth_page.dart';
import '../../config/app_colors.dart';
import 'activity_log_page.dart';
import 'avatar_widget.dart';
import 'edit_profil_page.dart';
import 'ubah_password_page.dart';

// =========================================================================
// HALAMAN PROFILE UTAMA
// =========================================================================
class ProfilPage extends StatefulWidget {
  final String userId;
  final String username;
  final VoidCallback? onLogout;
  final ValueChanged<String>? onNamaUpdated;

  const ProfilPage({
    super.key,
    required this.userId,
    this.username = 'User',
    this.onLogout,
    this.onNamaUpdated,
  });

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> {
  final ProfilController _controller = ProfilController();

  bool _isLoading = true;
  late String _namaLengkap;
  late String _email;
  String _noTelp = '';
  String _fotoProfil = 'avatar_1';
  bool _notifAktif = true;

  @override
  void initState() {
    super.initState();
    final cleanUser = widget.username.toLowerCase().replaceAll(' ', '');
    _namaLengkap = widget.username;
    _email = '${cleanUser.isEmpty ? 'user' : cleanUser}@mail.com';
    _muatProfil();
  }

  Future<void> _muatProfil() async {
    setState(() => _isLoading = true);
    final res = await _controller.getProfil(widget.userId);
    if (mounted) {
      if (res['success'] == true && res['profil'] != null) {
        final p = res['profil'];
        setState(() {
          _namaLengkap = p['nama_lengkap'] ?? widget.username;
          _email = p['email'] ?? _email;
          _noTelp = p['no_telp'] ?? '';
          _fotoProfil = p['foto_profil'] ?? 'avatar_1';
          _notifAktif = p['notif_aktif'] == 1 || p['notif_aktif'] == true;
          _isLoading = false;
        });
        await SessionManager.updateNamaLengkap(_namaLengkap);
        widget.onNamaUpdated?.call(_namaLengkap);
      } else {
        setState(() => _isLoading = false);
      }
    }
  }

  // Dialog Pengaturan Notifikasi
  void _tampilkanDialogNotifikasi() {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.creamBackground,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: const Text(
            'Pengaturan Notifikasi',
            style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark),
          ),
          content: SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Notifikasi Aplikasi',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
            subtitle: const Text('Aktifkan pengingat limit pengeluaran & target',
                style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
            activeThumbColor: AppColors.babyBluePrimary,
            value: _notifAktif,
            onChanged: (val) async {
              setDialogState(() => _notifAktif = val);
              setState(() => _notifAktif = val);
              await _controller.updateNotifikasi(widget.userId, val);
            },
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.babyBluePrimary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Tutup'),
            ),
          ],
        ),
      ),
    );
  }

  // Dialog Tentang Aplikasi
  void _tampilkanTentangAplikasi() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.creamBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.account_balance_wallet_rounded, color: AppColors.babyBluePrimary),
            SizedBox(width: 10),
            Text('FinFlow v1.0',
                style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)),
          ],
        ),
        content: const Text(
          'FinFlow adalah aplikasi pencatatan keuangan pribadi yang membantu mengelola pemasukan, pengeluaran, grafik analisis, target keuangan, dan batas pengeluaran harian secara terintegrasi.',
          style: TextStyle(fontSize: 13, color: AppColors.textMuted, height: 1.5),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.babyBluePrimary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Mengerti'),
          ),
        ],
      ),
    );
  }

  void _konfirmasiLogout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.creamBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Keluar dari Akun?',
            style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)),
        content: const Text('Anda akan kembali ke halaman login aplikasi.',
            style: TextStyle(color: AppColors.textMuted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await ProfilController.catatAktivitas(
                userId: widget.userId,
                modul: 'Autentikasi',
                aksi: 'Logout dari Aplikasi',
                detail: 'Pengguna keluar dari sesi',
              );
              await SessionManager.clearSession();
              if (widget.onLogout != null) {
                widget.onLogout!();
              } else if (mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const AuthPage()),
                  (route) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.expenseRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        backgroundColor: AppColors.creamBackground,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Profile',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _muatProfil,
        color: AppColors.babyBluePrimary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          child: Column(
            children: [
              // Header Profil (L05-01-01 Foto, L05-01-02 Nama, L05-01-03 Email)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.creamCard, width: 1.5),
                ),
                child: _isLoading
                    ? const Center(
                        child: Padding(
                          padding: EdgeInsets.all(20),
                          child: CircularProgressIndicator(color: AppColors.babyBluePrimary),
                        ),
                      )
                    : Row(
                        children: [
                          buildAvatarWidget(_fotoProfil, radius: 34),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _namaLengkap,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _email,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppColors.textMuted,
                                  ),
                                ),
                                if (_noTelp.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    _noTelp,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.babyBluePrimary,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
              ),
              const SizedBox(height: 20),

              // Edit Profil
              _buildMenuTile(
                icon: Icons.edit_note_rounded,
                title: 'Edit Profil',
                subtitle: 'Ubah foto, nama lengkap, email, dan telepon',
                onTap: () async {
                  final updated = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EditProfilPage(
                        userId: widget.userId,
                        controller: _controller,
                        initialNama: _namaLengkap,
                        initialEmail: _email,
                        initialNoTelp: _noTelp,
                        initialFoto: _fotoProfil,
                      ),
                    ),
                  );
                  if (updated == true) _muatProfil();
                },
              ),
              const SizedBox(height: 12),

              // Ubah Password 
              _buildMenuTile(
                icon: Icons.lock_outline_rounded,
                title: 'Ubah Password',
                subtitle: 'Perbarui kata sandi keamanan akun',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => UbahPasswordPage(
                        userId: widget.userId,
                        controller: _controller,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),

              // Log Aktivitas Sinkron & Aktual per Detik
              _buildMenuTile(
                icon: Icons.history_rounded,
                title: 'Log Aktivitas',
                subtitle: 'Riwayat seluruh aktivitas real-time hingga detik kejadian',
                badgeText: 'LIVE',
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ActivityLogPage(
                        userId: widget.userId,
                        controller: _controller,
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 12),

              // Notifikasi
              _buildMenuTile(
                icon: Icons.notifications_none_rounded,
                title: 'Notifikasi',
                subtitle: _notifAktif ? 'Status: Aktif' : 'Status: Nonaktif',
                onTap: _tampilkanDialogNotifikasi,
              ),
              const SizedBox(height: 12),

              // Tentang Aplikasi
              _buildMenuTile(
                icon: Icons.info_outline_rounded,
                title: 'Tentang Aplikasi',
                subtitle: 'Informasi versi dan pengembang FinFlow',
                onTap: _tampilkanTentangAplikasi,
              ),
              const SizedBox(height: 24),

              // Tombol Keluar (Logout)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _konfirmasiLogout,
                  icon: const Icon(Icons.logout_rounded, size: 18),
                  label: const Text('Keluar Akun', style: TextStyle(fontWeight: FontWeight.bold)),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFEBEE),
                    foregroundColor: AppColors.expenseRed,
                    side: const BorderSide(color: Color(0xFFFFCDD2)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    String? badgeText,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.creamCard, width: 1.5),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.babyBlueLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: AppColors.babyBluePrimary, size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.textDark,
                          ),
                        ),
                        if (badgeText != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.incomeGreen.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              badgeText,
                              style: const TextStyle(
                                color: AppColors.incomeGreen,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}

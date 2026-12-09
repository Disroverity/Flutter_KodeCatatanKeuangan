import 'dart:async';
import 'package:flutter/material.dart';

import '../../controllers/profil_controller.dart';
import '../../config/app_colors.dart';

// =========================================================================
// HALAMAN LOG AKTIVITAS SINKRON & REAL-TIME (PER DETIK)
// =========================================================================
class ActivityLogPage extends StatefulWidget {
  final String userId;
  final ProfilController controller;

  const ActivityLogPage({
    super.key,
    required this.userId,
    required this.controller,
  });

  @override
  State<ActivityLogPage> createState() => _ActivityLogPageState();
}

class _ActivityLogPageState extends State<ActivityLogPage> {
  List<Map<String, dynamic>> _logs = [];
  bool _isLoading = true;
  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    _fetchLogs();
    // Auto-sync tiap 15 detik agar log aktual secara sinkron
    _syncTimer = Timer.periodic(const Duration(seconds: 15), (_) => _fetchLogs(silent: true));
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchLogs({bool silent = false}) async {
    if (!silent && mounted) setState(() => _isLoading = true);
    final data = await widget.controller.getActivityLogs(widget.userId);
    if (mounted) {
      setState(() {
        _logs = data;
        _isLoading = false;
      });
    }
  }

  IconData _getModulIcon(String modul) {
    switch (modul) {
      case 'Autentikasi':
        return Icons.login_rounded;
      case 'Catatan Keuangan':
        return Icons.receipt_long_rounded;
      case 'Informasi Keuangan':
        return Icons.bar_chart_rounded;
      case 'Target Keuangan':
        return Icons.track_changes_rounded;
      case 'Profil':
        return Icons.person_outline_rounded;
      default:
        return Icons.history_rounded;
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
          'Log Aktivitas (Real-Time)',
          style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: AppColors.babyBluePrimary),
            onPressed: () => _fetchLogs(),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.babyBluePrimary))
          : _logs.isEmpty
              ? const Center(
                  child: Text(
                    'Belum ada riwayat aktivitas tercatat.',
                    style: TextStyle(color: AppColors.textMuted),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  itemCount: _logs.length,
                  itemBuilder: (context, index) {
                    final log = _logs[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.creamCard, width: 1.5),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: AppColors.babyBlueLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              _getModulIcon(log['modul'] ?? ''),
                              color: AppColors.babyBluePrimary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: AppColors.creamCard,
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        log['modul'] ?? 'Sistem',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      log['waktu_format'] ?? '',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.babyBluePrimary,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  log['aksi'] ?? '',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    color: AppColors.textDark,
                                  ),
                                ),
                                if ((log['detail'] ?? '').toString().isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    log['detail'],
                                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }
}

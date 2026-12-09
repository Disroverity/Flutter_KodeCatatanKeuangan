import 'package:flutter/material.dart';

import '../../utils/formatters.dart';
import '../../config/app_colors.dart';

// =========================================================================
// POP-UP & BANNER NOTIFIKASI LIMIT PENGELUARAN
// =========================================================================
Future<void> tampilkanNotifikasiLimitPengeluaran(
  BuildContext context, {
  required Map<String, dynamic> statusLimit,
  VoidCallback? onLihatTransaksi,
}) async {
  final bool notifPush = statusLimit['notifPush'] ?? true;
  if (!notifPush) return;

  final double totalHariIni = statusLimit['totalHariIni'] ?? 0.0;
  final double limit = statusLimit['limit'] ?? 100000.0;
  final double sisaLimit = statusLimit['sisaLimit'] ?? 0.0;
  final int persen = statusLimit['persen'] ?? 80;
  final ratio = limit > 0 ? (totalHariIni / limit).clamp(0.0, 1.0) : 0.0;

  // Banner Push Notifikasi
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      behavior: SnackBarBehavior.floating,
      margin: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
      backgroundColor: AppColors.textDark,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      content: Row(
        children: [
          const Icon(Icons.notifications_active_rounded, color: Color(0xFFFFD54F)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Limit harian hampir tercapai: ${formatRupiah(totalHariIni)} dari ${formatRupiah(limit)}.',
              style: const TextStyle(color: Colors.white, fontSize: 12),
            ),
          ),
        ],
      ),
    ),
  );

  // Pop-up Dialog Peringatan
  await showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: const BoxDecoration(
              color: Color(0xFFFFEBEE),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.warning_amber_rounded, color: AppColors.expenseRed, size: 30),
          ),
          const SizedBox(height: 14),
          const Text(
            'Pengeluaran Mendekati Limit',
            textAlign: TextAlign.center,
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17, color: AppColors.textDark),
          ),
          const SizedBox(height: 8),
          Text(
            'Pengeluaran hari ini sudah mencapai $persen% dari limit harian. Sisa limit ${formatRupiah(sisaLimit)}.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: AppColors.creamCard,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.expenseRed),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${formatRupiah(totalHariIni)} | ${formatRupiah(limit)}',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textDark),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(ctx);
                    if (onLihatTransaksi != null) onLihatTransaksi();
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textDark,
                    side: const BorderSide(color: AppColors.babyBlueSoft),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Lihat Transaksi', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.babyBluePrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Mengerti', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

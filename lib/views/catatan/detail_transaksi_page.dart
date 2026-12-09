import 'package:flutter/material.dart';

import '../../controllers/catatan_controller.dart';
import '../../utils/formatters.dart';
import '../../config/app_colors.dart';
import 'edit_transaksi_page.dart';

// =========================================================================
// HALAMAN DETAIL TRANSAKSI (EDIT & HAPUS)
// =========================================================================
class DetailTransaksiPage extends StatefulWidget {
  final Map transaksi;
  final String userId;
  final CatatanController controller;

  const DetailTransaksiPage({
    super.key,
    required this.transaksi,
    required this.userId,
    required this.controller,
  });

  @override
  State<DetailTransaksiPage> createState() => _DetailTransaksiPageState();
}

class _DetailTransaksiPageState extends State<DetailTransaksiPage> {
  bool _isDeleting = false;

  String _formatTanggal(DateTime date) {
    const bulan = [
      'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
      'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'
    ];
    return '${date.day} ${bulan[date.month - 1]} ${date.year}';
  }

  IconData _getCategoryIcon(String? kategori, String jenis) {
    if (jenis == 'Pemasukan') return Icons.account_balance_wallet_rounded;
    switch (kategori) {
      case 'Makanan & Minuman':
        return Icons.restaurant_rounded;
      case 'Transportasi':
        return Icons.directions_car_rounded;
      case 'Kebutuhan Harian / Pokok':
        return Icons.shopping_cart_rounded;
      case 'Hiburan / Gaya Hidup':
        return Icons.sports_esports_rounded;
      case 'Kesehatan':
        return Icons.medical_services_rounded;
      case 'Pendidikan':
        return Icons.school_rounded;
      case 'Fashion':
        return Icons.checkroom_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }

  Future<void> _konfirmasiHapus() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.creamBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'Hapus Transaksi?',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark),
        ),
        content: Text(
          'Catatan "${widget.transaksi['nama_catatan']}" akan dihapus permanen dan saldo akan dihitung ulang.',
          style: const TextStyle(color: AppColors.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.expenseRed,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi == true) {
      setState(() => _isDeleting = true);
      final res = await widget.controller.deleteTransaksi(
        transaksiId: widget.transaksi['id'],
        jenis: widget.transaksi['jenis'],
        userId: widget.userId,
      );
      setState(() => _isDeleting = false);

      if (res['success'] == true && mounted) {
        Navigator.pop(context, {'refresh': true, 'message': res['message']});
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPemasukan = widget.transaksi['jenis'] == 'Pemasukan';
    final DateTime tanggal = widget.transaksi['tanggal'] is DateTime
        ? widget.transaksi['tanggal']
        : DateTime.tryParse(widget.transaksi['tanggal'].toString()) ?? DateTime.now();
    final String deskripsi = (widget.transaksi['deskripsi'] ?? '').toString().trim();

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
          'Detail Transaksi',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Kartu Detail Transaksi
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.creamCard, width: 1.5),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isPemasukan
                              ? const Color(0xFFE8F5E9)
                              : AppColors.babyBlueLight,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          _getCategoryIcon(
                            widget.transaksi['kategori'] ?? 'Lainnya',
                            widget.transaksi['jenis'],
                          ),
                          color: isPemasukan
                              ? AppColors.incomeGreen
                              : AppColors.babyBluePrimary,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.transaksi['nama_catatan'] ?? '',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: AppColors.textDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              widget.transaksi['jenis'],
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '${isPemasukan ? '+' : '-'}${formatRupiah(widget.transaksi['jumlah'])}',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: isPemasukan
                                  ? AppColors.incomeGreen
                                  : AppColors.expenseRed,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatTanggal(tanggal),
                            style: const TextStyle(
                              color: AppColors.textMuted,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 16),
                    child: Divider(color: AppColors.creamCard, thickness: 1.2),
                  ),
                  const Text(
                    'Kategori',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.transaksi['kategori'] ?? (isPemasukan ? 'Pemasukan' : 'Lainnya'),
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textMuted,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Deskripsi',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppColors.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    deskripsi.isEmpty ? '-' : deskripsi,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Tombol Edit & Hapus
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final hasilEdit = await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EditTransaksiPage(
                            transaksi: widget.transaksi,
                            userId: widget.userId,
                            controller: widget.controller,
                          ),
                        ),
                      );
                      if (hasilEdit != null && hasilEdit is Map && hasilEdit['refresh'] == true && mounted) {
                        Navigator.pop(context, hasilEdit);
                      }
                    },
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text('Edit', style: TextStyle(fontWeight: FontWeight.bold)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.babyBluePrimary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _isDeleting ? null : _konfirmasiHapus,
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    label: _isDeleting
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.expenseRed),
                          )
                        : const Text('Hapus', style: TextStyle(fontWeight: FontWeight.bold)),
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
          ],
        ),
      ),
    );
  }
}

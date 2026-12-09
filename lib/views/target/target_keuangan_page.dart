import 'package:flutter/material.dart';

import '../../controllers/target_controller.dart';
import '../../models/target_keuangan.dart';
import '../../utils/formatters.dart';
import '../../config/app_colors.dart';
import 'detail_target_page.dart';
import 'limit_pengeluaran_harian_page.dart';
import 'tambah_target_page.dart';

// =========================================================================
// HALAMAN DAFTAR TARGET KEUANGAN
// =========================================================================
class TargetKeuanganPage extends StatefulWidget {
  final String userId;

  const TargetKeuanganPage({super.key, required this.userId});

  @override
  State<TargetKeuanganPage> createState() => _TargetKeuanganPageState();
}

class _TargetKeuanganPageState extends State<TargetKeuanganPage> {
  final TargetController _controller = TargetController();

  String _selectedFilter = 'Semua'; // btnFilter: Semua / Tabungan / Penghasilan
  bool _isLoading = true;

  List<TargetKeuangan> _targets = [];
  bool _isLimitAktif = false;
  double _jumlahLimit = 100000;
  int _ambangPersen = 80;
  bool _notifPush = true;
  double _pengeluaranHariIni = 0;

  @override
  void initState() {
    super.initState();
    _muatDataTarget();
  }

  Future<void> _muatDataTarget() async {
    setState(() => _isLoading = true);
    final res = await _controller.ambilDaftarTarget(widget.userId);
    if (mounted) {
      setState(() {
        _targets = List<TargetKeuangan>.from(res['targets'] ?? []);
        _isLimitAktif = res['is_aktif'] ?? false;
        _jumlahLimit = res['jumlah_limit'] ?? 100000.0;
        _ambangPersen = res['ambang_persen'] ?? 80;
        _notifPush = res['notif_push'] ?? true;
        _pengeluaranHariIni = res['pengeluaran_hari_ini'] ?? 0.0;
        _isLoading = false;
      });
    }
  }

  List<TargetKeuangan> get _filteredTargets {
    if (_selectedFilter == 'Semua') return _targets;
    return _targets.where((t) => t.jenis == _selectedFilter).toList();
  }

  @override
  Widget build(BuildContext context) {
    final limitRatio = _jumlahLimit > 0
        ? (_pengeluaranHariIni / _jumlahLimit).clamp(0.0, 1.0)
        : 0.0;

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        backgroundColor: AppColors.creamBackground,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Target Keuangan',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _muatDataTarget,
        color: AppColors.babyBluePrimary,
        child: Column(
          children: [
            // 1. KARTU BIRU: Panel Limit Pengeluaran Hari Ini
            Container(
              margin: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF6BA8EE), Color(0xFF9AC5F4)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.babyBluePrimary.withValues(alpha: 0.25),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Text(
                            'Limit Pengeluaran Hari Ini',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (!_isLimitAktif) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.white24,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                'Nonaktif',
                                style: TextStyle(color: Colors.white, fontSize: 10),
                              ),
                            ),
                          ],
                        ],
                      ),
                      InkWell(
                        onTap: () async {
                          final updated = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => LimitPengeluaranHarianPage(
                                userId: widget.userId,
                                controller: _controller,
                                initialAktif: _isLimitAktif,
                                initialLimit: _jumlahLimit,
                                initialAmbang: _ambangPersen,
                                initialNotifPush: _notifPush,
                                pengeluaranHariIni: _pengeluaranHariIni,
                              ),
                            ),
                          );
                          if (updated == true) _muatDataTarget();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.25),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Text(
                            'Atur',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        formatRupiah(_pengeluaranHariIni),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        ' / ${formatRupiah(_jumlahLimit)}',
                        style: const TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: limitRatio,
                      minHeight: 8,
                      backgroundColor: Colors.white.withValues(alpha: 0.3),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        limitRatio >= (_ambangPersen / 100) ? const Color(0xFFFFD54F) : Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // 2. TOMBOL AKSI UTAMA: + Tambah Target
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () async {
                    final added = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => TambahTargetPage(
                          userId: widget.userId,
                          controller: _controller,
                        ),
                      ),
                    );
                    if (added == true) _muatDataTarget();
                  },
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                  label: const Text(
                    '+ Tambah Target',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.babyBluePrimary,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 18),

            // 3. FILTER CHIPS: Semua / Tabungan / Penghasilan
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: ['Semua', 'Tabungan', 'Penghasilan'].map((jenis) {
                  final isSelected = _selectedFilter == jenis;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(jenis),
                      selected: isSelected,
                      onSelected: (_) => setState(() => _selectedFilter = jenis),
                      selectedColor: AppColors.babyBluePrimary,
                      backgroundColor: AppColors.creamCard,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppColors.textDark,
                        fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                        side: BorderSide(
                          color: isSelected ? AppColors.babyBluePrimary : Colors.transparent,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),
            
            // Daftar Kartu Target (itmTarget)
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.babyBluePrimary))
                  : _filteredTargets.isEmpty
                      ? const Center(
                          child: Text(
                            'Belum ada target keuangan.\nTekan "+ Tambah" untuk membuat target baru.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textMuted, fontSize: 14, height: 1.5),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                          itemCount: _filteredTargets.length,
                          itemBuilder: (context, index) {
                            final item = _filteredTargets[index];
                            final isTabungan = item.jenis == 'Tabungan';

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: Material(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(18),
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(18),
                                  onTap: () async {
                                    // Membuka Detail Target
                                    final refresh = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => DetailTargetPage(
                                          target: item,
                                          controller: _controller,
                                          isLimitAktif: _isLimitAktif,
                                          jumlahLimit: _jumlahLimit,
                                          ambangPersen: _ambangPersen,
                                          notifPush: _notifPush,
                                          pengeluaranHariIni: _pengeluaranHariIni,
                                        ),
                                      ),
                                    );
                                    if (refresh == true) _muatDataTarget();
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(color: AppColors.creamCard, width: 1.5),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 44,
                                              height: 44,
                                              decoration: BoxDecoration(
                                                color: isTabungan
                                                    ? AppColors.babyBlueLight
                                                    : const Color(0xFFE8F5E9),
                                                borderRadius: BorderRadius.circular(12),
                                              ),
                                              child: Icon(
                                                isTabungan
                                                    ? Icons.savings_outlined
                                                    : Icons.trending_up_rounded,
                                                color: isTabungan
                                                    ? AppColors.babyBluePrimary
                                                    : AppColors.incomeGreen,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    item.namaTarget,
                                                    style: const TextStyle(
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: 15,
                                                      color: AppColors.textDark,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 2),
                                                  Text(
                                                    item.jenis,
                                                    style: const TextStyle(
                                                      color: AppColors.textMuted,
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            Text(
                                              '${item.persenTercapai}%',
                                              style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 14,
                                                color: AppColors.babyBluePrimary,
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            const Icon(Icons.chevron_right_rounded,
                                                color: AppColors.textMuted, size: 20),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        // pbTarget: Progress bar
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(6),
                                          child: LinearProgressIndicator(
                                            value: item.rasioPencapaian,
                                            minHeight: 7,
                                            backgroundColor: AppColors.creamCard,
                                            valueColor: AlwaysStoppedAnimation<Color>(
                                              isTabungan
                                                  ? AppColors.babyBluePrimary
                                                  : AppColors.incomeGreen,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 10),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Text(
                                              '${formatRupiah(item.nominalTerkumpul)} dari ${formatRupiah(item.nominalTarget)}',
                                              style: const TextStyle(
                                                  fontSize: 12, color: AppColors.textMuted),
                                            ),
                                            Text(
                                              '${item.sisaHari} hari lagi',
                                              style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: AppColors.textDark,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

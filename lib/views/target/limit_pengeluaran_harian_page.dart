import 'package:flutter/material.dart';

import '../../controllers/target_controller.dart';
import '../../utils/formatters.dart';
import '../../utils/ribuan_input_formatter.dart';
import '../../config/app_colors.dart';

// =========================================================================
// LIMIT PENGELUARAN HARIAN
// =========================================================================
class LimitPengeluaranHarianPage extends StatefulWidget {
  final String userId;
  final TargetController controller;
  final bool initialAktif;
  final double initialLimit;
  final int initialAmbang;
  final bool initialNotifPush;
  final double pengeluaranHariIni;

  const LimitPengeluaranHarianPage({
    super.key,
    required this.userId,
    required this.controller,
    required this.initialAktif,
    required this.initialLimit,
    required this.initialAmbang,
    required this.initialNotifPush,
    required this.pengeluaranHariIni,
  });

  @override
  State<LimitPengeluaranHarianPage> createState() => _LimitPengeluaranHarianPageState();
}

class _LimitPengeluaranHarianPageState extends State<LimitPengeluaranHarianPage> {
  late bool _aktifLimit;
  late TextEditingController _limitController;
  late int _ambangPersen;
  late bool _notifPush;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _aktifLimit = widget.initialAktif;
    _limitController = TextEditingController(text: formatRibuan(widget.initialLimit));
    _ambangPersen = widget.initialAmbang;
    _notifPush = widget.initialNotifPush;
  }

  @override
  void dispose() {
    _limitController.dispose();
    super.dispose();
  }

  double get _currentLimitVal =>
      parseNominal(_limitController.text) ?? 100000.0;

  Future<void> _simpanPengaturan() async {
    final limitVal = _currentLimitVal;
    if (_aktifLimit && limitVal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jumlah limit per hari harus lebih dari 0!'),
          backgroundColor: AppColors.expenseRed,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    final res = await widget.controller.saveLimitHarian(
      userId: widget.userId,
      isAktif: _aktifLimit,
      jumlahLimit: limitVal,
      ambangPersen: _ambangPersen,
      notifPush: _notifPush,
    );
    setState(() => _isSaving = false);

    if (res['success'] == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(res['message']), backgroundColor: AppColors.babyBluePrimary),
      );
      Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final limitVal = _currentLimitVal;
    final pemicuNominal = limitVal * (_ambangPersen / 100);
    final progressRatio = limitVal > 0 ? (widget.pengeluaranHariIni / limitVal).clamp(0.0, 1.0) : 0.0;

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
          'Limit Pengeluaran Harian',
          style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 19),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // swAktifkanLimit
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.babyBluePrimary,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Aktifkan limit harian',
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                        Text('Batasi total pengeluaran per hari',
                            style: TextStyle(color: Colors.white70, fontSize: 12)),
                      ],
                    ),
                  ),
                  Switch(
                    value: _aktifLimit,
                    activeThumbColor: Colors.white,
                    activeTrackColor: Colors.white38,
                    onChanged: (val) => setState(() => _aktifLimit = val),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // txtJumlahLimit
            const Text('Jumlah Limit per Hari',
                style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 14)),
            const SizedBox(height: 6),
            TextField(
              controller: _limitController,
              keyboardType: TextInputType.number,
              inputFormatters: const [RibuanInputFormatter(maxDigits: 13)],
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                prefixText: 'Rp ',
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
              ),
            ),
            const SizedBox(height: 18),

            // rbAmbang: 70% / 80% / 90% / 100%
            const Text('Ingatkan saya saat pengeluaran mencapai',
                style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 14)),
            const SizedBox(height: 10),
            Row(
              children: [70, 80, 90, 100].map((persen) {
                final isSelected = _ambangPersen == persen;
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: SizedBox(
                        width: double.infinity,
                        child: Text('$persen%', textAlign: TextAlign.center),
                      ),
                      selected: isSelected,
                      onSelected: (_) => setState(() => _ambangPersen = persen),
                      selectedColor: AppColors.babyBluePrimary,
                      backgroundColor: Colors.white,
                      labelStyle: TextStyle(
                        color: isSelected ? Colors.white : AppColors.textDark,
                        fontWeight: FontWeight.bold,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: isSelected ? AppColors.babyBluePrimary : AppColors.babyBlueSoft,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 18),

            // swNotifPush
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.creamCard, width: 1.5),
              ),
              child: Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Notifikasi push',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textDark)),
                        Text('Pengingat saat mendekati atau melebihi limit',
                            style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  Switch(
                    value: _notifPush,
                    activeThumbColor: AppColors.babyBluePrimary,
                    onChanged: (val) => setState(() => _notifPush = val),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // pnlPengeluaranHariIni
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.creamCard, width: 1.5),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Pengeluaran Hari Ini',
                      style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Text(
                        formatRupiah(widget.pengeluaranHariIni),
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark),
                      ),
                      Text(
                        ' / ${formatRupiah(limitVal)}',
                        style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progressRatio,
                      minHeight: 8,
                      backgroundColor: AppColors.creamCard,
                      valueColor: const AlwaysStoppedAnimation<Color>(AppColors.babyBluePrimary),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Notifikasi dikirim saat mencapai ${formatRupiah(pemicuNominal)} ($_ambangPersen%)',
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),

            // btnBatal & btnSimpan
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
                    onPressed: _isSaving ? null : _simpanPengaturan,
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
}

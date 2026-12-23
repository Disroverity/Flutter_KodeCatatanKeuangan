import 'package:flutter/material.dart';

import '../../controllers/target_controller.dart';
import '../../models/target_keuangan.dart';
import '../../utils/formatters.dart';
import '../../utils/ribuan_input_formatter.dart';
import '../../config/app_colors.dart';

// =========================================================================
// HALAMAN TAMBAH TARGET (DAN MODE EDIT TARGET)
// =========================================================================
class TambahTargetPage extends StatefulWidget {
  final String userId;
  final TargetController controller;
  final TargetKeuangan? existingTarget; // Jika diisi, berfungsi sebagai Form Edit

  const TambahTargetPage({
    super.key,
    required this.userId,
    required this.controller,
    this.existingTarget,
  });

  @override
  State<TambahTargetPage> createState() => _TambahTargetPageState();
}

class _TambahTargetPageState extends State<TambahTargetPage> {
  late String _jenisTarget;
  late TextEditingController _namaController;
  late TextEditingController _nominalController;
  late TextEditingController _terkumpulController;
  late TextEditingController _keteranganController;
  DateTime? _tenggat;
  bool _batasiHarian = false;
  String? _pesanError; // lblPesanError
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final t = widget.existingTarget;
    _jenisTarget = t?.jenis ?? 'Tabungan';
    _namaController = TextEditingController(text: t?.namaTarget ?? '');
    _nominalController = TextEditingController(
        text: t != null ? formatRibuan(t.nominalTarget) : '');
    _terkumpulController = TextEditingController(
        text: t != null ? formatRibuan(t.nominalTerkumpul) : '0');
    _keteranganController = TextEditingController(text: t?.keterangan ?? '');
    _tenggat = t?.tenggat;
    _batasiHarian = t?.batasiHarian ?? false;
  }

  @override
  void dispose() {
    _namaController.dispose();
    _nominalController.dispose();
    _terkumpulController.dispose();
    _keteranganController.dispose();
    super.dispose();
  }

  Future<void> _pilihTenggat() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _tenggat ?? DateTime.now().add(const Duration(days: 30)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2035),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.babyBluePrimary,
              onPrimary: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() {
        _tenggat = picked;
        _pesanError = null;
      });
    }
  }

  Future<void> _prosesSimpan() async {
    final err = widget.controller.validasiDataTarget(
      namaTarget: _namaController.text,
      nominalText: _nominalController.text,
      tenggat: _tenggat,
      terkumpulText: _terkumpulController.text,
    );

    if (err != null) {
      setState(() => _pesanError = err);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err), backgroundColor: AppColors.expenseRed),
      );
      return;
    }

    setState(() {
      _pesanError = null;
      _isSaving = true;
    });

    final nominal = parseNominal(_nominalController.text)!;
    final terkumpul = parseNominal(_terkumpulController.text) ??
        0.0;

    final Map<String, dynamic> res;
    if (widget.existingTarget == null) {
      res = await widget.controller.simpanTarget(
        userId: widget.userId,
        jenis: _jenisTarget,
        namaTarget: _namaController.text.trim(),
        nominalTarget: nominal,
        nominalTerkumpul: terkumpul,
        tenggat: _tenggat!,
        keterangan: _keteranganController.text.trim(),
        batasiHarian: _batasiHarian,
      );
    } else {
      res = await widget.controller.updateTarget(
        targetId: widget.existingTarget!.targetId,
        jenis: _jenisTarget,
        namaTarget: _namaController.text.trim(),
        nominalTarget: nominal,
        nominalTerkumpul: terkumpul,
        tenggat: _tenggat!,
        keterangan: _keteranganController.text.trim(),
      );
    }

    setState(() => _isSaving = false);

    if (mounted) {
      if (res['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(res['message'] ?? 'Target berhasil disimpan!'),
            backgroundColor: AppColors.babyBluePrimary,
          ),
        );
        Navigator.pop(context, true);
      } else {
        setState(() => _pesanError = res['message']);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingTarget != null;

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        backgroundColor: AppColors.creamBackground,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          isEdit ? 'Edit Target' : 'Tambah Target',
          style: const TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // tabJenisTarget: Tabungan / Penghasilan
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.creamCard,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: ['Tabungan', 'Penghasilan'].map((jenis) {
                  final isSelected = _jenisTarget == jenis;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _jenisTarget = jenis),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.babyBluePrimary
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          jenis,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white : AppColors.textMuted,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 18),

            // txtNamaTarget
            const Text('Nama Target',
                style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 14)),
            const SizedBox(height: 6),
            TextField(
              controller: _namaController,
              decoration: InputDecoration(
                hintText: _jenisTarget == 'Penghasilan'
                    ? 'Contoh: Freelancer Design'
                    : 'Contoh: Laptop Baru',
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
            const SizedBox(height: 16),

            // txtJumlahTarget
            const Text('Jumlah Target',
                style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 14)),
            const SizedBox(height: 6),
            TextField(
              controller: _nominalController,
              keyboardType: TextInputType.number,
              inputFormatters: const [RibuanInputFormatter(maxDigits: 13)],
              decoration: InputDecoration(
                hintText: '5.000.000',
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
            const SizedBox(height: 16),

            // Nominal Terkumpul (Progres saat ini)
            const Text('Nominal Terkumpul Saat Ini',
                style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 14)),
            const SizedBox(height: 6),
            TextField(
              controller: _terkumpulController,
              keyboardType: TextInputType.number,
              inputFormatters: const [RibuanInputFormatter(maxDigits: 13)],
              decoration: InputDecoration(
                hintText: '0',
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
            const SizedBox(height: 16),

            // dtTenggat: Jangka Waktu (Tenggat)
            const Text('Jangka Waktu (Tenggat)',
                style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 14)),
            const SizedBox(height: 6),
            InkWell(
              onTap: _pilihTenggat,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: _pesanError != null && _tenggat == null
                        ? AppColors.expenseRed
                        : AppColors.babyBlueSoft,
                    width: 1.5,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded,
                        size: 18, color: AppColors.babyBluePrimary),
                    const SizedBox(width: 10),
                    Text(
                      _tenggat == null
                          ? 'DD/MM/YYYY'
                          : '${_tenggat!.day.toString().padLeft(2, '0')}/${_tenggat!.month.toString().padLeft(2, '0')}/${_tenggat!.year}',
                      style: TextStyle(
                        color: _tenggat == null ? AppColors.textMuted : AppColors.textDark,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // lblPesanError
            if (_pesanError != null) ...[
              const SizedBox(height: 6),
              Text(
                _pesanError!,
                style: const TextStyle(
                  color: AppColors.expenseRed,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            const SizedBox(height: 16),

            // txtKeterangan
            const Text('Keterangan (Opsional)',
                style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 14)),
            const SizedBox(height: 6),
            TextField(
              controller: _keteranganController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Masukkan keterangan',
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
            const SizedBox(height: 16),

            // swBatasiHarian: Batasi pengeluaran harian (Hanya saat Tambah Target)
            if (!isEdit)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.babyBlueLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.babyBlueSoft),
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Batasi pengeluaran harian',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: AppColors.textDark,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Aktifkan limit dan notifikasi peringatan',
                            style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: _batasiHarian,
                      activeThumbColor: AppColors.babyBluePrimary,
                      onChanged: (val) => setState(() => _batasiHarian = val),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 26),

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
                    onPressed: _isSaving ? null : _prosesSimpan,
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

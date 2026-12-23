import 'package:flutter/material.dart';

import '../../controllers/catatan_controller.dart';
import '../../config/app_colors.dart';
import '../../utils/formatters.dart';
import '../../utils/ribuan_input_formatter.dart';

// =========================================================================
// HALAMAN EDIT TRANSAKSI (PRE-FILLED DATA SEBELUMNYA)
// =========================================================================
class EditTransaksiPage extends StatefulWidget {
  final Map transaksi;
  final String userId;
  final CatatanController controller;

  const EditTransaksiPage({
    super.key,
    required this.transaksi,
    required this.userId,
    required this.controller,
  });

  @override
  State<EditTransaksiPage> createState() => _EditTransaksiPageState();
}

class _EditTransaksiPageState extends State<EditTransaksiPage> {
  late String _jenisTransaksi;
  late String _selectedKategori;
  late DateTime _selectedDate;
  late TextEditingController _namaController;
  late TextEditingController _nominalController;
  late TextEditingController _deskripsiController;
  bool _isSaving = false;

  final List<String> _kategoriPengeluaran = [
    'Makanan & Minuman',
    'Transportasi',
    'Kebutuhan Harian / Pokok',
    'Hiburan / Gaya Hidup',
    'Kesehatan',
    'Pendidikan',
    'Fashion',
    'Lainnya',
  ];

  @override
  void initState() {
    super.initState();
    // Pre-fill seluruh nilai yang telah diinput user sebelumnya
    _jenisTransaksi = widget.transaksi['jenis'] ?? 'Pengeluaran';
    final katAwal = widget.transaksi['kategori'] ?? 'Makanan & Minuman';
    _selectedKategori = _kategoriPengeluaran.contains(katAwal) ? katAwal : 'Lainnya';
    _selectedDate = widget.transaksi['tanggal'] is DateTime
        ? widget.transaksi['tanggal']
        : DateTime.tryParse(widget.transaksi['tanggal'].toString()) ?? DateTime.now();
    _namaController = TextEditingController(text: widget.transaksi['nama_catatan'] ?? '');
    final double nominalAwal = double.tryParse(widget.transaksi['jumlah'].toString()) ?? 0.0;
    _nominalController = TextEditingController(
      text: formatRibuan(nominalAwal),
    );
    _deskripsiController = TextEditingController(text: widget.transaksi['deskripsi'] ?? '');
  }

  @override
  void dispose() {
    _namaController.dispose();
    _nominalController.dispose();
    _deskripsiController.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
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
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _prosesSimpanEdit() async {
    final errorMsg = widget.controller.validateForm(
      namaCatatan: _namaController.text,
      nominalText: _nominalController.text,
      jenis: _jenisTransaksi,
      kategori: _selectedKategori,
      tanggal: _selectedDate,
    );

    if (errorMsg != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMsg), backgroundColor: AppColors.expenseRed),
      );
      return;
    }

    final rawJumlah = _nominalController.text
        .replaceAll('Rp', '')
        .replaceAll('.', '')
        .replaceAll(',', '')
        .trim();

    final parsedJumlah = double.tryParse(rawJumlah);
    if (parsedJumlah == null || parsedJumlah <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Jumlah harus diisi dengan angka yang valid!'),
          backgroundColor: AppColors.expenseRed,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final res = await widget.controller.simpanEdit(
      transaksiId: int.parse(widget.transaksi['id'].toString()),
      userId: widget.userId,
      jenisLama: widget.transaksi['jenis'],
      jenisBaru: _jenisTransaksi,
      namaCatatan: _namaController.text.trim(),
      jumlah: parsedJumlah,
      kategori: _selectedKategori,
      tanggal: _selectedDate,
      deskripsi: _deskripsiController.text.trim(),
    );

    if (mounted) {
      setState(() => _isSaving = false);
      if (res['success'] == true) {
        Navigator.pop(context, {'refresh': true, 'message': res['message']});
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message'] ?? 'Gagal memperbarui transaksi'), backgroundColor: AppColors.expenseRed),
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
          'Edit Transaksi',
          style: TextStyle(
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
            // Tab Switch Pemasukan | Pengeluaran
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.creamCard,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: ['Pemasukan', 'Pengeluaran'].map((jenis) {
                  final isSelected = _jenisTransaksi == jenis;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _jenisTransaksi = jenis),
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
            const SizedBox(height: 20),

            const Text(
              'Nama Catatan',
              style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 14),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _namaController,
              decoration: InputDecoration(
                hintText: 'Masukkan nama catatan',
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

            const Text(
              'Jumlah',
              style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 14),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _nominalController,
              keyboardType: TextInputType.number,
              inputFormatters: const [RibuanInputFormatter(maxDigits: 10)],
              decoration: InputDecoration(
                hintText: 'Masukkan nominal',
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

            if (_jenisTransaksi == 'Pengeluaran') ...[
              const Text(
                'Kategori',
                style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 14),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _selectedKategori,
                decoration: InputDecoration(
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
                items: _kategoriPengeluaran
                    .map((kat) => DropdownMenuItem(value: kat, child: Text(kat)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) setState(() => _selectedKategori = val);
                },
              ),
              const SizedBox(height: 16),
            ],

            const Text(
              'Tanggal',
              style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 14),
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: _pilihTanggal,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.babyBlueSoft),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today_rounded, size: 18, color: AppColors.babyBluePrimary),
                    const SizedBox(width: 10),
                    Text(
                      '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                      style: const TextStyle(color: AppColors.textDark, fontSize: 15),
                    ),
                    const Spacer(),
                    const Icon(Icons.arrow_drop_down_rounded, color: AppColors.textMuted),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            const Text(
              'Deskripsi (opsional)',
              style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.textDark, fontSize: 14),
            ),
            const SizedBox(height: 6),
            TextField(
              controller: _deskripsiController,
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
            const SizedBox(height: 28),

            // Tombol Batal & Simpan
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
                    onPressed: _isSaving ? null : _prosesSimpanEdit,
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

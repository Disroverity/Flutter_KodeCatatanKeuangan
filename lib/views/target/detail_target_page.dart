import 'package:flutter/material.dart';

import '../../controllers/target_controller.dart';
import '../../models/target_keuangan.dart';
import '../../utils/formatters.dart';
import '../../utils/ribuan_input_formatter.dart';
import '../../config/app_colors.dart';
import 'limit_pengeluaran_harian_page.dart';
import 'tambah_target_page.dart';

// =========================================================================
// DETAIL TARGET (STATEFUL AGAR PROGRES LANGSUNG TER-UPDATE)
// =========================================================================
class DetailTargetPage extends StatefulWidget {
  final TargetKeuangan target;
  final TargetController controller;
  final bool isLimitAktif;
  final double jumlahLimit;
  final int ambangPersen;
  final bool notifPush;
  final double pengeluaranHariIni;

  const DetailTargetPage({
    super.key,
    required this.target,
    required this.controller,
    required this.isLimitAktif,
    required this.jumlahLimit,
    required this.ambangPersen,
    required this.notifPush,
    required this.pengeluaranHariIni,
  });

  @override
  State<DetailTargetPage> createState() => _DetailTargetPageState();
}

class _DetailTargetPageState extends State<DetailTargetPage> {
  late TargetKeuangan _target;
  bool _adaPerubahan = false;

  @override
  void initState() {
    super.initState();
    _target = widget.target;
  }

  String _formatTenggat(DateTime d) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
    return '${d.day} ${months[d.month - 1]} ${d.year}';
  }

  Future<void> _konfirmasiHapus() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.creamBackground,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Hapus Target?',
            style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.textDark)),
        content: Text('Target "${_target.namaTarget}" akan dihapus secara permanen.',
            style: const TextStyle(color: AppColors.textMuted)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal', style: TextStyle(color: AppColors.textMuted)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.expenseRed,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final res = await widget.controller.deleteTarget(_target.targetId);
      if (res['success'] == true && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message']), backgroundColor: AppColors.babyBluePrimary),
        );
        Navigator.pop(context, true);
      }
    }
  }

  Future<void> _tampilkanDialogTambahProgres() async {
    final TextEditingController nominalInputCtrl = TextEditingController();
    String? errorText;
    bool isSubmitting = false;

    final isTabungan = _target.jenis == 'Tabungan';
    final judulDialog = isTabungan ? 'Tambah Tabungan' : 'Tambah Pencapaian';

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: AppColors.creamBackground,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
              title: Text(
                judulDialog,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: AppColors.textDark,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Target: ${_target.namaTarget}\nSisa target: ${formatRupiah(_target.sisaNominal)}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    controller: nominalInputCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: const [RibuanInputFormatter(maxDigits: 13)],
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: 'Nominal Tambahan',
                      hintText: 'Contoh: 100.000',
                      prefixText: 'Rp ',
                      errorText: errorText,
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
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    children: [50000, 100000, 500000].map((val) {
                      final label = val >= 1000 ? '+${val ~/ 1000}rb' : '+$val';
                      return ActionChip(
                        label: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)),
                        backgroundColor: AppColors.babyBlueLight,
                        labelStyle: const TextStyle(color: AppColors.babyBluePrimary),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                          side: const BorderSide(color: AppColors.babyBlueSoft),
                        ),
                        onPressed: () {
                          final current = parseNominal(nominalInputCtrl.text) ??
                              0;
                          nominalInputCtrl.text = formatRibuan(current + val);
                          setDialogState(() => errorText = null);
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.pop(ctx),
                  child: const Text('Batal', style: TextStyle(color: AppColors.textMuted)),
                ),
                ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final clean = nominalInputCtrl.text
                              .replaceAll('.', '')
                              .replaceAll(',', '')
                              .trim();
                          final val = double.tryParse(clean);

                          if (val == null || val <= 0) {
                            setDialogState(() {
                              errorText = 'Masukkan nominal valid lebih dari 0';
                            });
                            return;
                          }

                          setDialogState(() {
                            errorText = null;
                            isSubmitting = true;
                          });

                          final res = await widget.controller.tambahProgresTarget(
                            targetId: _target.targetId,
                            tambahanNominal: val,
                          );

                          if (ctx.mounted) Navigator.pop(ctx);

                          if (mounted) {
                            if (res['success'] == true) {
                              // Update langsung progress bar & angka di halaman Detail Target
                              setState(() {
                                _adaPerubahan = true;
                                _target = TargetKeuangan(
                                  targetId: _target.targetId,
                                  userId: _target.userId,
                                  jenis: _target.jenis,
                                  namaTarget: _target.namaTarget,
                                  nominalTarget: _target.nominalTarget,
                                  nominalTerkumpul: _target.nominalTerkumpul + val,
                                  tenggat: _target.tenggat,
                                  keterangan: _target.keterangan,
                                  batasiHarian: _target.batasiHarian,
                                );
                              });

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(res['message'] ?? 'Progres berhasil ditambahkan!'),
                                  backgroundColor: AppColors.babyBluePrimary,
                                ),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(res['message'] ?? 'Gagal menambahkan progres! Pastikan server sudah di-restart.'),
                                  backgroundColor: AppColors.expenseRed,
                                ),
                              );
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.babyBluePrimary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: isSubmitting
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                        )
                      : const Text('Simpan', style: TextStyle(fontWeight: FontWeight.bold)),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isTabungan = _target.jenis == 'Tabungan';

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) Navigator.pop(context, _adaPerubahan);
      },
      child: Scaffold(
        backgroundColor: AppColors.creamBackground,
        appBar: AppBar(
          backgroundColor: AppColors.creamBackground,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textDark),
            onPressed: () => Navigator.pop(context, _adaPerubahan),
          ),
          title: const Text(
            'Detail Target',
            style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 19),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              // Kartu Utama Detail Target
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.creamCard, width: 1.5),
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
                            color: isTabungan ? AppColors.babyBlueLight : const Color(0xFFE8F5E9),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            isTabungan ? Icons.savings_outlined : Icons.trending_up_rounded,
                            color: isTabungan ? AppColors.babyBluePrimary : AppColors.incomeGreen,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _target.namaTarget,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 17,
                                  color: AppColors.textDark,
                                ),
                              ),
                              Text(
                                _target.jenis,
                                style: const TextStyle(color: AppColors.textMuted, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          formatRupiah(_target.nominalTarget),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: AppColors.babyBluePrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${_target.persenTercapai}% tercapai',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textDark),
                        ),
                        Text(
                          formatRupiah(_target.nominalTerkumpul),
                          style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _target.rasioPencapaian,
                        minHeight: 10,
                        backgroundColor: AppColors.creamCard,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          isTabungan ? AppColors.babyBluePrimary : AppColors.incomeGreen,
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 16),
                      child: Divider(color: AppColors.creamCard, thickness: 1.2),
                    ),
                    _buildDetailRow('Tenggat', _formatTenggat(_target.tenggat)),
                    const SizedBox(height: 10),
                    _buildDetailRow('Sisa Waktu', '${_target.sisaHari} hari lagi'),
                    const SizedBox(height: 10),
                    _buildDetailRow('Sisa Nominal', formatRupiah(_target.sisaNominal)),
                    const SizedBox(height: 10),
                    _buildDetailRow(
                        'Saran Alokasi Harian', '${formatRupiah(_target.saranAlokasiHarian)} / hari'),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 14),
                      child: Divider(color: AppColors.creamCard, thickness: 1.2),
                    ),
                    const Text('Keterangan',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textDark)),
                    const SizedBox(height: 4),
                    Text(
                      _target.keterangan.trim().isEmpty ? '-' : _target.keterangan,
                      style: const TextStyle(fontSize: 13, color: AppColors.textMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Tombol Aksi Cepat: Tambah Progres / Nabung
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _tampilkanDialogTambahProgres,
                  icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
                  label: Text(
                    isTabungan ? 'Tambah Tabungan / Progres' : 'Tambah Pencapaian Penghasilan',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isTabungan ? AppColors.babyBluePrimary : AppColors.incomeGreen,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              // btnLimitHarian
              InkWell(
                onTap: () async {
                  final updated = await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => LimitPengeluaranHarianPage(
                        userId: _target.userId,
                        controller: widget.controller,
                        initialAktif: widget.isLimitAktif,
                        initialLimit: widget.jumlahLimit,
                        initialAmbang: widget.ambangPersen,
                        initialNotifPush: widget.notifPush,
                        pengeluaranHariIni: widget.pengeluaranHariIni,
                      ),
                    ),
                  );
                  if (updated == true && mounted) Navigator.pop(context, true);
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                  decoration: BoxDecoration(
                    color: AppColors.babyBlueLight,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.babyBlueSoft),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.notifications_active_outlined,
                          color: AppColors.babyBluePrimary, size: 22),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Limit Pengeluaran Harian',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textDark),
                            ),
                            Text(
                              widget.isLimitAktif
                                  ? 'Aktif (${formatRupiah(widget.jumlahLimit)} / hari)'
                                  : 'Belum diaktifkan',
                              style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.babyBluePrimary),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // btnEdit & btnHapus
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        final edited = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => TambahTargetPage(
                              userId: _target.userId,
                              controller: widget.controller,
                              existingTarget: _target,
                            ),
                          ),
                        );
                        if (edited == true && mounted) Navigator.pop(context, true);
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
                      onPressed: _konfirmasiHapus,
                      icon: const Icon(Icons.delete_outline_rounded, size: 18),
                      label: const Text('Hapus', style: TextStyle(fontWeight: FontWeight.bold)),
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
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textMuted)),
        Text(value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textDark)),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../../controllers/laporan_controller.dart';
import '../../controllers/profil_controller.dart';
import '../../utils/berkas_penyimpan.dart';
import '../../utils/formatters.dart';
import '../../config/app_colors.dart';
import 'donut_chart_painter.dart';

// =========================================================================
// HALAMAN DETAIL GRAFIK & EKSPOR
// =========================================================================
class DetailGrafikPage extends StatefulWidget {
  final String userId;
  final String initialPeriode;

  const DetailGrafikPage({
    super.key,
    required this.userId,
    this.initialPeriode = 'Bulan ini',
  });

  @override
  State<DetailGrafikPage> createState() => _DetailGrafikPageState();
}

class _DetailGrafikPageState extends State<DetailGrafikPage> {
  final LaporanController _controller = LaporanController();

  late DateTime _startDate;
  late DateTime _endDate;
  bool _isLoading = true;
  bool _isExporting = false;

  double _totalPemasukan = 0;
  double _totalPengeluaran = 0;
  double _saldo = 0;
  Map<String, double> _kategoriPengeluaran = {};
  List _transaksiList = [];

  final List<Color> _chartColors = const [
    Color(0xFF5C9CE6),
    Color(0xFF81C784),
    Color(0xFFFFB74D),
    Color(0xFFBA68C8),
    Color(0xFFE57373),
    Color(0xFF4DB6AC),
    Color(0xFF90A4AE),
  ];

  @override
  void initState() {
    super.initState();
    final range = _controller.hitungRentangPeriodeDate(widget.initialPeriode);
    _startDate = range['startDate']!;
    _endDate = range['endDate']!;
    _muatDataRange();
  }

  Future<void> _muatDataRange() async {
    setState(() => _isLoading = true);
    final res = await _controller.filterByCustomDateRange(
        widget.userId, _startDate, _endDate);

    if (mounted) {
      setState(() {
        _totalPemasukan = res['total_pemasukan'];
        _totalPengeluaran = res['total_pengeluaran'];
        _saldo = res['saldo'];
        _kategoriPengeluaran =
            Map<String, double>.from(res['kategori_pengeluaran']);
        _transaksiList = res['transaksi'];
        _isLoading = false;
      });
    }
  }

// Picker_Date: DateRangePicker
  Future<void> _pilihRentangTanggal() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      initialDateRange: DateTimeRange(start: _startDate, end: _endDate),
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
        _startDate = DateTime(
          picked.start.year,
          picked.start.month,
          picked.start.day,
          0,
          0,
          0,
        );
        _endDate = DateTime(
          picked.end.year,
          picked.end.month,
          picked.end.day,
          23,
          59,
          59,
        );
      });
      await _muatDataRange();
    }
  }

  String _formatShortDate(DateTime d) => '${d.day}/${d.month}/${d.year}';

  String _buildPeriodeLabel() {
    final samaHari = _startDate.year == _endDate.year &&
        _startDate.month == _endDate.month &&
        _startDate.day == _endDate.day;
    if (samaHari) {
      return _formatShortDate(_startDate);
    }
    return '${_formatShortDate(_startDate)} - ${_formatShortDate(_endDate)}';
  }

 // Btn_CSV: Unduh Laporan (CSV)
  Future<void> _handleUnduhCSV() async {
    setState(() => _isExporting = true);
    final label =
        '${_formatShortDate(_startDate)} - ${_formatShortDate(_endDate)}';
    final hasil = await _controller.exportToCSV(
      transaksi: _transaksiList,
      periodeLabel: label,
    );
    if (mounted) setState(() => _isExporting = false);
    if (!mounted) return;

    // Catat aktivitas hanya bila berkas benar-benar tersimpan
    if (hasil.tersimpan) {
      await ProfilController.catatAktivitas(
        userId: widget.userId,
        modul: 'Informasi Keuangan',
        aksi: 'Unduh Laporan CSV',
        detail: 'Periode: $label (${hasil.namaBerkas})',
      );
      if (!mounted) return;
    }

    _tampilkanHasilEkspor(hasil, 'CSV');
  }

  // Pesan hasil ekspor: berhasil disimpan, dibatalkan pengguna, atau gagal.
  void _tampilkanHasilEkspor(HasilEkspor hasil, String jenis) {
    final String pesan;
    final Color warna;
    switch (hasil.status) {
      case HasilSimpan.tersimpan:
        pesan = 'Laporan $jenis "${hasil.namaBerkas}" berhasil disimpan!';
        warna = AppColors.babyBluePrimary;
      case HasilSimpan.dibatalkan:
        pesan = 'Penyimpanan laporan $jenis dibatalkan.';
        warna = AppColors.textMuted;
      case HasilSimpan.gagal:
        pesan = 'Gagal menyimpan laporan $jenis. Silakan coba lagi.';
        warna = AppColors.expenseRed;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(pesan),
        backgroundColor: warna,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // Btn_PDF: Ekspor Ringkasan (PDF)
 Future<void> _handleEksporPDF() async {
    setState(() => _isExporting = true);
    final label =
        '${_formatShortDate(_startDate)} - ${_formatShortDate(_endDate)}';

    final logs = await ProfilController().getActivityLogs(widget.userId);

    final hasil = await _controller.exportToPDF(
      totalPemasukan: _totalPemasukan,
      totalPengeluaran: _totalPengeluaran,
      saldo: _saldo,
      kategoriPengeluaran: _kategoriPengeluaran,
      transaksi: _transaksiList, // gunakan _transaksiList jika di halaman utama
      auditLogs: logs,
      periodeLabel: label,
    );
    if (mounted) setState(() => _isExporting = false);
    if (!mounted) return;

    if (hasil.tersimpan) {
      await ProfilController.catatAktivitas(
        userId: widget.userId,
        modul: 'Informasi Keuangan',
        aksi: 'Ekspor Laporan Transparan PDF',
        detail: 'Periode: $label (${hasil.namaBerkas})',
      );
      if (!mounted) return;
    }

    _tampilkanHasilEkspor(hasil, 'PDF');
  }

  @override
  Widget build(BuildContext context) {
    final entries = _kategoriPengeluaran.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final maxVal = entries.isEmpty
        ? 1.0
        : entries.map((e) => e.value).reduce((a, b) => a > b ? a : b);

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
          'Detail Grafik',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.bold,
            fontSize: 19,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          children: [
            // Picker_Date: Range Kalender
            InkWell(
              onTap: _pilihRentangTanggal,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.babyBlueSoft, width: 1.5),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_month_rounded,
                        color: AppColors.babyBluePrimary, size: 22),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '${_formatShortDate(_startDate)}  -  ${_formatShortDate(_endDate)}',
                        style: const TextStyle(
                          color: AppColors.textDark,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down_rounded,
                        color: AppColors.textMuted),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 80),
                child: CircularProgressIndicator(
                    color: AppColors.babyBluePrimary),
              )
            else ...[
              // Kartu 1: Donut Chart + Legenda di Samping Kanan
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.creamCard, width: 1.5),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 135,
                      height: 135,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(135, 135),
                            painter: DonutChartPainter(
                              values: entries.map((e) => e.value).toList(),
                              colors: _chartColors,
                              strokeWidth: 24,
                            ),
                          ),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                formatRupiah(_totalPengeluaran),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                  color: AppColors.textDark,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: entries.isEmpty
                          ? const Text(
                              'Belum ada pengeluaran.',
                              style: TextStyle(
                                  color: AppColors.textMuted, fontSize: 12),
                            )
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: List.generate(entries.length, (i) {
                                final item = entries[i];
                                final color =
                                    _chartColors[i % _chartColors.length];
                                final persen = _totalPengeluaran > 0
                                    ? ((item.value / _totalPengeluaran) * 100)
                                        .round()
                                    : 0;

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 7),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                          color: color,
                                          shape: BoxShape.circle,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          item.key,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppColors.textDark,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '$persen%',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textMuted,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Kartu 2: Bar Chart Pengeluaran per Kategori
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.creamCard, width: 1.5),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Perbandingan Pengeluaran Kategori',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: AppColors.textDark,
                      ),
                    ),
                    const SizedBox(height: 20),
                    if (entries.isEmpty)
                      const SizedBox(
                        height: 150,
                        child: Center(
                          child: Text(
                            'Belum ada data grafik batang.',
                            style: TextStyle(
                                color: AppColors.textMuted, fontSize: 13),
                          ),
                        ),
                      )
                    else
                      SizedBox(
                        height: 195,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: List.generate(entries.length, (i) {
                            final item = entries[i];
                            final color =
                                _chartColors[i % _chartColors.length];
                            final ratio = maxVal > 0 ? (item.value / maxVal) : 0.0;
                            final barHeight = (ratio * 130).clamp(12.0, 130.0);
                            final labelK = item.value >= 1000
                                ? '${(item.value / 1000).round()}k'
                                : '${item.value.toInt()}';

                            return Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.end,
                                  children: [
                                    Text(
                                      labelK,
                                      style: const TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textMuted,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 350),
                                      width: 28,
                                      height: barHeight,
                                      decoration: BoxDecoration(
                                        color: color,
                                        borderRadius: const BorderRadius.vertical(
                                          top: Radius.circular(14),
                                          bottom: Radius.circular(6),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    SizedBox(
                                      height: 28,
                                      child: Text(
                                        item.key,
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: AppColors.textDark,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Tombol Btn_CSV & Btn_PDF
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isExporting ? null : _handleUnduhCSV,
                      icon: const Icon(Icons.table_chart_outlined, size: 18),
                      label: const Text(
                        'Unduh Laporan\n(CSV)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.babyBlueLight,
                        foregroundColor: AppColors.babyBluePrimary,
                        side: const BorderSide(color: AppColors.babyBlueSoft),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _isExporting ? null : _handleEksporPDF,
                      icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                      label: const Text(
                        'Ekspor Ringkasan\n(PDF)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.bold),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.babyBluePrimary,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18)),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

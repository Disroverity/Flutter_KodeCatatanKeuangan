import 'package:flutter/material.dart';

import '../../controllers/laporan_controller.dart';
import '../../utils/formatters.dart';
import '../../config/app_colors.dart';
import 'detail_grafik_page.dart';
import 'donut_chart_painter.dart';

// =========================================================================
// HALAMAN INFORMASI KEUANGAN UTAMA
// =========================================================================
class InformasiKeuanganPage extends StatefulWidget {
  final String userId;

  const InformasiKeuanganPage({super.key, required this.userId});

  @override
  State<InformasiKeuanganPage> createState() => _InformasiKeuanganPageState();
}

class _InformasiKeuanganPageState extends State<InformasiKeuanganPage> {
  final LaporanController _controller = LaporanController();

  // Ddl_Periode: 'Hari ini' / 'Minggu ini' / 'Bulan ini'
  String _selectedPeriode = 'Bulan ini';
  bool _isLoading = true;

  double _totalPemasukan = 0;
  double _totalPengeluaran = 0;
  double _saldo = 0;
  Map<String, double> _kategoriPengeluaran = {};
  List _transaksiList = [];

  final List<Color> _chartColors = const [
    Color(0xFF5C9CE6), // Baby Blue Primary
    Color(0xFF81C784), // Soft Green
    Color(0xFFFFB74D), // Soft Amber
    Color(0xFFBA68C8), // Soft Purple
    Color(0xFFE57373), // Soft Coral
    Color(0xFF4DB6AC), // Soft Teal
    Color(0xFF90A4AE), // Cool Grey
  ];

  @override
  void initState() {
    super.initState();
    _muatDataPeriode(_selectedPeriode);
  }

  Future<void> _muatDataPeriode(String periode) async {
    setState(() => _isLoading = true);
    final res = await _controller.loadDashboardData(widget.userId, periode);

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

  @override
  Widget build(BuildContext context) {
    final entries = _kategoriPengeluaran.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        backgroundColor: AppColors.creamBackground,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Informasi Keuangan',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => _muatDataPeriode(_selectedPeriode),
        color: AppColors.babyBluePrimary,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Label & Dropdown Ddl_Periode
              const Text(
                'Periode',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.babyBlueSoft, width: 1.5),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedPeriode,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded,
                        color: AppColors.babyBluePrimary),
                    style: const TextStyle(
                      color: AppColors.textDark,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                    items: ['Hari ini', 'Minggu ini', 'Bulan ini']
                        .map((item) =>
                            DropdownMenuItem(value: item, child: Text(item)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null && val != _selectedPeriode) {
                        setState(() => _selectedPeriode = val);
                        _muatDataPeriode(val);
                      }
                    },
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 3 Kartu Mini: Pemasukan, Pengeluaran, Saldo
              Row(
                children: [
                  Expanded(
                    child: _buildSummaryBox(
                      label: 'Pemasukan',
                      value: formatRupiah(_totalPemasukan),
                      icon: Icons.arrow_upward_rounded,
                      iconColor: AppColors.incomeGreen,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildSummaryBox(
                      label: 'Pengeluaran',
                      value: formatRupiah(_totalPengeluaran),
                      icon: Icons.arrow_downward_rounded,
                      iconColor: AppColors.expenseRed,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _buildSummaryBox(
                      label: 'Saldo',
                      value: formatRupiah(_saldo),
                      icon: Icons.account_balance_wallet_outlined,
                      iconColor: AppColors.babyBluePrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Kartu Donut/Pie Chart: Pengeluaran berdasarkan Kategori + Btn_Detail ("Lihat detail")
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Pengeluaran berdasarkan Kategori',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppColors.textDark,
                          ),
                        ),
                        // Btn_Detail: Lihat detail 
                        InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => DetailGrafikPage(
                                  userId: widget.userId,
                                  initialPeriode: _selectedPeriode,
                                ),
                              ),
                            );
                          },
                          child: const Text(
                            'Lihat detail',
                            style: TextStyle(
                              color: AppColors.babyBluePrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),

                    if (_isLoading)
                      const SizedBox(
                        height: 200,
                        child: Center(
                          child: CircularProgressIndicator(
                              color: AppColors.babyBluePrimary),
                        ),
                      )
                    else ...[
                      // Donut / Pie Chart dengan Total di Tengah
                      Center(
                        child: SizedBox(
                          width: 190,
                          height: 190,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              CustomPaint(
                                size: const Size(190, 190),
                                painter: DonutChartPainter(
                                  values: entries.map((e) => e.value).toList(),
                                  colors: _chartColors,
                                ),
                              ),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    formatRupiah(_totalPengeluaran),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),

                      // Legenda Kategori + Persentase
                      if (entries.isEmpty)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.symmetric(vertical: 12),
                            child: Text(
                              'Belum ada data pengeluaran pada periode ini.',
                              style: TextStyle(
                                  color: AppColors.textMuted, fontSize: 13),
                            ),
                          ),
                        )
                      else
                        Column(
                          children: List.generate(entries.length, (i) {
                            final item = entries[i];
                            final color =
                                _chartColors[i % _chartColors.length];
                            final persen = _totalPengeluaran > 0
                                ? ((item.value / _totalPengeluaran) * 100)
                                    .round()
                                : 0;

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                children: [
                                  Container(
                                    width: 11,
                                    height: 11,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      item.key,
                                      style: const TextStyle(
                                        color: AppColors.textDark,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '$persen%',
                                    style: const TextStyle(
                                      color: AppColors.textMuted,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryBox({
    required String label,
    required String value,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.creamCard, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: iconColor),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

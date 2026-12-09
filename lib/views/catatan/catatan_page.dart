import 'package:flutter/material.dart';

import '../../controllers/catatan_controller.dart';
import '../../models/catatan_keuangan.dart';
import '../../controllers/target_controller.dart';
import '../../utils/formatters.dart';
import '../../config/app_colors.dart';
import 'detail_transaksi_page.dart';
import 'edit_preset_page.dart';
import 'form_tambah_transaksi_page.dart';
import '../target/notifikasi_limit_pengeluaran.dart';

class CatatanKeuanganPage extends StatefulWidget {
  final String userId;

  const CatatanKeuanganPage({super.key, required this.userId});

  @override
  State<CatatanKeuanganPage> createState() => _CatatanKeuanganPageState();
}

class _CatatanKeuanganPageState extends State<CatatanKeuanganPage> {
  final CatatanController _controller = CatatanController();
  late CatatanKeuangan _catatanKeuangan;

  String _selectedFilter = 'Semua';

  // List transaksi awal (menggunakan List agar aman dari pemotongan bracket)
  final List _transactions = [];

  final List _presets = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _catatanKeuangan = CatatanKeuangan(userId: widget.userId);
    _loadDataDariDatabase(); 
  }

  Future<void> _loadDataDariDatabase() async {
    final data = await _controller.fetchTransactions(widget.userId);
    double totalMasuk = 0;
    double totalKeluar = 0;

    for (var tx in data) {
      if (tx['jenis'] == 'Pemasukan') {
        totalMasuk += (tx['jumlah'] as double);
      } else {
        totalKeluar += (tx['jumlah'] as double);
      }
    }

    if (mounted) {
      setState(() {
        _transactions.clear();
        _transactions.addAll(data);
        _catatanKeuangan = CatatanKeuangan(
          userId: widget.userId,
          totalPemasukan: totalMasuk,
          totalPengeluaran: totalKeluar,
          saldo: totalMasuk - totalKeluar,
        );
        _isLoading = false;
      });
    }
  }

  List get _filteredTransactions {
    if (_selectedFilter == 'Semua') return _transactions;
    return _transactions.where((tx) => tx['jenis'] == _selectedFilter).toList();
  }

  String _formatTanggal(DateTime date) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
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

  void _bukaFormTambahTransaksi() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FormTambahTransaksiPage(
          catatanKeuangan: _catatanKeuangan,
          controller: _controller,
          currentPresetCount: _presets.length,
        ),
      ),
    );

    if (result != null && result is Map && result['data'] != null) {
      setState(() {
        _transactions.insert(0, result['data']);
        if (result['presetAdded'] == true) {
          _presets.add(result['data']);
        }
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: AppColors.babyBluePrimary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
      if (result['data']['jenis'] == 'Pengeluaran' && mounted) {
        final statusLimit =
            await TargetController().cekStatusLimitHarian(widget.userId);
        if (statusLimit['mendekatiLimit'] == true && mounted) {
          await tampilkanNotifikasiLimitPengeluaran(
            context,
            statusLimit: statusLimit,
            onLihatTransaksi: () {
              setState(() {
                _selectedFilter = 'Pengeluaran';
              });
            },
          );
        }
      }
    }
  }

  void _tampilkanModalPreset() async {
    List daftarPreset = await _controller.fetchPresets(widget.userId);
    if (!mounted) return;

    String selectedTabJenis = 'Pengeluaran';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.creamBackground,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final filteredPresets = daftarPreset
                .where((p) => p['jenis'] == selectedTabJenis)
                .toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.65,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Pilih Preset',
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textDark,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close_rounded,
                          color: AppColors.textDark,
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColors.creamCard,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: ['Pemasukan', 'Pengeluaran'].map((jenis) {
                        final isSelected = selectedTabJenis == jenis;
                        return Expanded(
                          child: GestureDetector(
                            onTap: () =>
                                setModalState(() => selectedTabJenis = jenis),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(vertical: 11),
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
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: filteredPresets.isEmpty
                        ? Center(
                            child: Text(
                              'Belum ada preset $selectedTabJenis.\nCentang "Jadikan preset?" saat menambah transaksi.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          )
                        : ListView.builder(
                            itemCount: filteredPresets.length,
                            itemBuilder: (context, index) {
                              final preset = filteredPresets[index];
                              final isPemasukan =
                                  preset['jenis'] == 'Pemasukan';

                              return Container(
                                margin: const EdgeInsets.only(bottom: 10),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: AppColors.creamCard,
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: isPemasukan
                                            ? const Color(0xFFE8F5E9)
                                            : AppColors.babyBlueLight,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Icon(
                                        _getCategoryIcon(
                                          preset['kategori'],
                                          preset['jenis'],
                                        ),
                                        color: isPemasukan
                                            ? AppColors.incomeGreen
                                            : AppColors.babyBluePrimary,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            preset['nama_catatan'],
                                            style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 15,
                                              color: AppColors.textDark,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            formatRupiah(preset['jumlah']),
                                            style: const TextStyle(
                                              color: AppColors.textMuted,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      icon: const Icon(
                                        Icons.more_vert_rounded,
                                        color: AppColors.textMuted,
                                      ),
                                      color: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      onSelected: (value) async {
                                        if (value == 'edit') {
                                          final updated = await Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  EditPresetPage(
                                                    preset: preset,
                                                    controller: _controller,
                                                  ),
                                            ),
                                          );
                                          if (updated == true) {
                                            final refreshed = await _controller
                                                .fetchPresets(widget.userId);
                                            setModalState(
                                              () => daftarPreset = refreshed,
                                            );
                                          }
                                        } else if (value == 'delete') {
                                          final ok = await _controller
                                              .deletePreset(
                                                preset['preset_id'],
                                              );
                                          if (ok) {
                                            setModalState(() {
                                              daftarPreset.removeWhere(
                                                (p) =>
                                                    p['preset_id'] ==
                                                    preset['preset_id'],
                                              );
                                            });
                                          }
                                        }
                                      },
                                      itemBuilder: (context) => [
                                        const PopupMenuItem(
                                          value: 'edit',
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.edit_outlined,
                                                size: 18,
                                                color: AppColors.textDark,
                                              ),
                                              SizedBox(width: 8),
                                              Text('Edit'),
                                            ],
                                          ),
                                        ),
                                        const PopupMenuItem(
                                          value: 'delete',
                                          child: Row(
                                            children: [
                                              Icon(
                                                Icons.delete_outline_rounded,
                                                size: 18,
                                                color: AppColors.expenseRed,
                                              ),
                                              SizedBox(width: 8),
                                              Text(
                                                'Delete',
                                                style: TextStyle(
                                                  color: AppColors.expenseRed,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                    InkWell(
                                      onTap: () async {
                                        Navigator.pop(context);
                                        final res = await _controller
                                            .executeQuickInput(
                                              preset['preset_id'],
                                            );
                                        if (res['success'] == true && mounted) {
                                          await _loadDataDariDatabase();
                                          ScaffoldMessenger.of(
                                            this.context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(res['message']),
                                              backgroundColor:
                                                  AppColors.babyBluePrimary,
                                              behavior:
                                                  SnackBarBehavior.floating,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                              ),
                                            ),
                                          );
                                          if (preset['jenis'] == 'Pengeluaran' && mounted) {
                                            final statusLimit =
                                                await TargetController().cekStatusLimitHarian(widget.userId);
                                            if (statusLimit['mendekatiLimit'] == true && mounted) {
                                              await tampilkanNotifikasiLimitPengeluaran(
                                                this.context,
                                                statusLimit: statusLimit,
                                                onLihatTransaksi: () {
                                                  setState(() {
                                                    _selectedFilter = 'Pengeluaran';
                                                  });
                                                },
                                              );
                                            }
                                          }
                                        }           
                                      },
                                      borderRadius: BorderRadius.circular(20),
                                      child: Container(
                                        width: 34,
                                        height: 34,
                                        decoration: const BoxDecoration(
                                          color: AppColors.babyBlueLight,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.add_rounded,
                                          color: AppColors.babyBluePrimary,
                                          size: 20,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.creamBackground,
      appBar: AppBar(
        backgroundColor: AppColors.creamBackground,
        elevation: 0,
        centerTitle: true,
        title: const Text(
          'Catatan Keuangan',
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
      ),
      body: Column(
        children: [
          // Kartu Ringkasan Saldo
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
                const Text(
                  'Saldo Tercatat',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  formatRupiah(_catatanKeuangan.hitungSaldo()),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 14,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildMiniStat(
                        'Pemasukan',
                        formatRupiah(_catatanKeuangan.getTotalPemasukan()),
                        Icons.arrow_downward_rounded,
                      ),
                      Container(width: 1, height: 28, color: Colors.white30),
                      _buildMiniStat(
                        'Pengeluaran',
                        formatRupiah(_catatanKeuangan.getTotalPengeluaran()),
                        Icons.arrow_upward_rounded,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Tombol Aksi Utama: Btn_Tambah & Btn_Preset
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: ElevatedButton.icon(
                    onPressed: _bukaFormTambahTransaksi,
                    icon: const Icon(
                      Icons.add_circle_outline_rounded,
                      size: 20,
                    ),
                    label: const Text(
                      '+ Catatan Baru',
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
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: OutlinedButton.icon(
                    onPressed: _tampilkanModalPreset, // <-- Ganti blok SnackBar tadi dengan baris ini saja
                    icon: const Icon(Icons.bolt_rounded, size: 20),
                    label: const Text(
                      '+ Input Cepat',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.babyBlueLight,
                      foregroundColor: AppColors.babyBluePrimary,
                      side: const BorderSide(color: AppColors.babyBlueSoft),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // Filter Chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: ['Semua', 'Pemasukan', 'Pengeluaran'].map((filter) {
                final isSelected = _selectedFilter == filter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: isSelected,
                    onSelected: (_) => setState(() => _selectedFilter = filter),
                    selectedColor: AppColors.babyBluePrimary,
                    backgroundColor: AppColors.creamCard,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : AppColors.textDark,
                      fontWeight: isSelected
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected
                            ? AppColors.babyBluePrimary
                            : Colors.transparent,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 12),

          // Riwayat Transaksi (List_Tx)
          Expanded(
            child: _filteredTransactions.isEmpty
                ? const Center(
                    child: Text(
                      'Belum ada catatan transaksi.\nKlik "+ Catatan Baru" untuk mulai mencatat.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  )
                : ListView.builder(
                    // <-- Ganti 'child:' menjadi ':'
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 4,
                    ),
                    itemCount: _filteredTransactions.length,
                    itemBuilder: (context, index) {
                      final tx = _filteredTransactions[index];
                      final isPemasukan = tx['jenis'] == 'Pemasukan';

                      return InkWell(
                        borderRadius: BorderRadius.circular(16),
                        onTap: () async {
                          debugPrint('Item diklik: ${tx['nama_catatan']} (ID: ${tx['id']})');
                          final hasilAksi = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => DetailTransaksiPage(
                                transaksi: tx,
                                userId: widget.userId,
                                controller: _controller,
                              ),
                            ),
                          );
                          // Jika user melakukan Edit atau Hapus, refresh data & tampilkan SnackBar
                          if (hasilAksi != null &&
                              hasilAksi is Map &&
                              hasilAksi['refresh'] == true) {
                            await _loadDataDariDatabase();
                            if (mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    hasilAksi['message'] ?? 'Data diperbarui',
                                  ),
                                  backgroundColor: AppColors.babyBluePrimary,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              );
                            }
                          }
                        },

                        child: Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.creamCard,
                              width: 1.5,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            leading: Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: isPemasukan
                                    ? const Color(0xFFE8F5E9)
                                    : AppColors.babyBlueLight,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                _getCategoryIcon(tx['kategori'], tx['jenis']),
                                color: isPemasukan
                                    ? AppColors.incomeGreen
                                    : AppColors.babyBluePrimary,
                              ),
                            ),
                            title: Text(
                              tx['nama_catatan'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textDark,
                                fontSize: 15,
                              ),
                            ),
                            subtitle: Text(
                              tx['jenis'],
                              style: const TextStyle(
                                color: AppColors.textMuted,
                                fontSize: 12,
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${isPemasukan ? '+' : '-'}${formatRupiah(tx['jumlah'])}',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: isPemasukan
                                            ? AppColors.incomeGreen
                                            : AppColors.expenseRed,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _formatTanggal(tx['tanggal']),
                                      style: const TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: 11,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  color: AppColors.textMuted,
                                  size: 20,
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMiniStat(String label, String value, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: Colors.white, size: 16),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white70, fontSize: 11),
            ),
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

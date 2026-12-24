class TargetKeuangan {
  // Atribut Private (-)
  final int _targetId;
  final String _userId;
  final String _jenis; // 'Tabungan' atau 'Penghasilan'
  final String _namaTarget;
  final double _nominalTarget;
  final double _nominalTerkumpul;
  final DateTime _tenggat;
  final String _keterangan;
  final bool _batasiHarian;

  // Constructor
  TargetKeuangan({
    required int targetId,
    required String userId,
    required String jenis,
    required String namaTarget,
    required double nominalTarget,
    required double nominalTerkumpul,
    required DateTime tenggat,
    String keterangan = '',
    bool batasiHarian = false,
  })  : _targetId = targetId,
        _userId = userId,
        _jenis = jenis,
        _namaTarget = namaTarget,
        _nominalTarget = nominalTarget,
        _nominalTerkumpul = nominalTerkumpul,
        _tenggat = tenggat,
        _keterangan = keterangan,
        _batasiHarian = batasiHarian;

  // Public Getters (+)
  int get targetId => _targetId;
  String get userId => _userId;
  String get jenis => _jenis;
  String get namaTarget => _namaTarget;
  double get nominalTarget => _nominalTarget;
  double get nominalTerkumpul => _nominalTerkumpul;
  DateTime get tenggat => _tenggat;
  String get keterangan => _keterangan;
  bool get batasiHarian => _batasiHarian;

  factory TargetKeuangan.fromJson(Map<String, dynamic> json) {
    return TargetKeuangan(
      targetId: int.tryParse(json['target_id'].toString()) ?? 0,
      userId: json['user_id']?.toString() ?? '',
      jenis: json['jenis']?.toString() ?? 'Tabungan',
      namaTarget: json['nama_target']?.toString() ?? '',
      nominalTarget: double.tryParse(json['nominal_target'].toString()) ?? 0.0,
      nominalTerkumpul: double.tryParse(json['nominal_terkumpul'].toString()) ?? 0.0,
      tenggat: DateTime.tryParse(json['tenggat'].toString()) ?? DateTime.now(),
      keterangan: json['keterangan']?.toString() ?? '',
      batasiHarian: json['batasi_harian'] == 1 || json['batasi_harian'] == true,
    );
  }

  // Persentase pencapaian (0.0 - 1.0)
  double get rasioPencapaian {
    if (_nominalTarget <= 0) return 0.0;
    return (_nominalTerkumpul / _nominalTarget).clamp(0.0, 1.0);
  }

  int get persenTercapai => (rasioPencapaian * 100).round();

  double get sisaNominal => (_nominalTarget - _nominalTerkumpul).clamp(0.0, double.infinity);

  int get sisaHari {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final deadline = DateTime(_tenggat.year, _tenggat.month, _tenggat.day);
    final diff = deadline.difference(today).inDays;
    return diff < 0 ? 0 : diff;
  }

  double get saranAlokasiHarian {
    if (sisaNominal <= 0) return 0.0;
    final hari = sisaHari <= 0 ? 1 : sisaHari;
    return sisaNominal / hari;
  }
}

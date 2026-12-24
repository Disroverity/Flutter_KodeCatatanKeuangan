class LimitPengeluaranHarian {
  // Atribut Private (-)
  final int? _limitId;
  final String _userId;
  final double _nominalLimit;
  final double _terpakaiHariIni;
  final DateTime? _tanggal;
  final bool _aktif;
  final int _ambangPersen;
  final bool _notifPush;

  // Constructor
  LimitPengeluaranHarian({
    int? limitId,
    required String userId,
    required double nominalLimit,
    double terpakaiHariIni = 0,
    DateTime? tanggal,
    bool aktif = true,
    int ambangPersen = 80,
    bool notifPush = true,
  })  : _limitId = limitId,
        _userId = userId,
        _nominalLimit = nominalLimit,
        _terpakaiHariIni = terpakaiHariIni,
        _tanggal = tanggal,
        _aktif = aktif,
        _ambangPersen = ambangPersen,
        _notifPush = notifPush;

  // Public Getters (+)
  int? get limitId => _limitId;
  String get userId => _userId;
  double get nominalLimit => _nominalLimit;
  double get terpakaiHariIni => _terpakaiHariIni;
  DateTime? get tanggal => _tanggal;
  bool get aktif => _aktif;
  int get ambangPersen => _ambangPersen;
  bool get notifPush => _notifPush;

  double get sisaLimit =>
      (_nominalLimit - _terpakaiHariIni) < 0 ? 0 : _nominalLimit - _terpakaiHariIni;

  bool get isMelewatiLimit => _terpakaiHariIni > _nominalLimit;

  // Public Methods (+) - Kontrak Async (delegasi ke Controller/ApiClient)
  Future<bool> loadLimit() async => true;
  Future<bool> saveLimit() async => true;
  Future<bool> updateLimit() async => true;
  Future<bool> deleteLimit() async => true;
}

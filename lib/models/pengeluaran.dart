class Pengeluaran {
  // Atribut Private (-)
  final int? _pengeluaranId;
  final int _catatanId;
  final double _jumlah;
  final String _kategori;
  final DateTime _date;
  final String? _deskripsi;
  final String _namaCatatan;

  // Constructor
  Pengeluaran({
    this._pengeluaranId,
    required this._catatanId,
    required this._jumlah,
    required this._kategori,
    required this._date,
    this._deskripsi,
    required this._namaCatatan,
  });

  // Public Getters (+)
  int? get pengeluaranId => _pengeluaranId;
  int get catatanId => _catatanId;
  double get jumlah => _jumlah;
  String get kategori => _kategori;
  DateTime get date => _date;
  String? get deskripsi => _deskripsi;
  String get namaCatatan => _namaCatatan;

  // Public Methods (+) - CRUD Lengkap
  Future<bool> addPengeluaran() async {
    return true;
  }

  Future<bool> updatePengeluaran() async {
    return true;
  }

  Future<bool> deletePengeluaran() async {
    return true;
  }
}
class Pemasukan {
  // Atribut Private (-)
  final int? _pemasukanId;
  final int _catatanId;
  final double _jumlah;
  final String _kategori;
  final DateTime _date;
  final String? _deskripsi;
  final String _namaCatatan;

  // Constructor
  Pemasukan({
    this._pemasukanId,
    required this._catatanId,
    required this._jumlah,
    this._kategori = 'Pemasukan',
    required this._date,
    this._deskripsi,
    required this._namaCatatan,
  });

  // Public Getters (+)
  int? get pemasukanId => _pemasukanId;
  int get catatanId => _catatanId;
  double get jumlah => _jumlah;
  String get kategori => _kategori;
  DateTime get date => _date;
  String? get deskripsi => _deskripsi;
  String get namaCatatan => _namaCatatan;

  // Public Methods (+) - CRUD Lengkap
  Future<bool> addPemasukan() async {
    return true;
  }

  Future<bool> updatePemasukan() async {
    return true;
  }

  Future<bool> deletePemasukan() async {
    return true;
  }
}

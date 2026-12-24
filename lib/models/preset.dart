class Preset {
  // Atribut Private (-)
  final int? _presetId;
  final String _userId;
  final String _jenis;
  final String _namaCatatan;
  final double _jumlah;
  final String _kategori;
  final String _deskripsi;

  // Constructor
  Preset({
    int? presetId,
    required String userId,
    required String jenis,
    required String namaCatatan,
    required double jumlah,
    required String kategori,
    String deskripsi = '',
  })  : _presetId = presetId,
        _userId = userId,
        _jenis = jenis,
        _namaCatatan = namaCatatan,
        _jumlah = jumlah,
        _kategori = kategori,
        _deskripsi = deskripsi;

  // Public Getters (+)
  int? get presetId => _presetId;
  String get userId => _userId;
  String get jenis => _jenis;
  String get namaCatatan => _namaCatatan;
  double get jumlah => _jumlah;
  String get kategori => _kategori;
  String get deskripsi => _deskripsi;

  factory Preset.fromJson(Map json) {
    return Preset(
      presetId: json['preset_id'],
      userId: json['user_id']?.toString() ?? '',
      jenis: json['jenis'] ?? 'Pengeluaran',
      namaCatatan: json['nama_catatan'] ?? '',
      jumlah: double.tryParse(json['jumlah'].toString()) ?? 0.0,
      kategori: json['kategori'] ?? 'Lainnya',
      deskripsi: json['deskripsi'] ?? '',
    );
  }

  Map toJson() {
    return {
      'preset_id': _presetId,
      'user_id': _userId,
      'jenis': _jenis,
      'nama_catatan': _namaCatatan,
      'jumlah': _jumlah,
      'kategori': _kategori,
      'deskripsi': _deskripsi,
    };
  }
}
